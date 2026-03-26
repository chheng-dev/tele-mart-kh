#!/bin/bash

# Enhanced Safe Migration Script for Drizzle ORM
# Combines the robustness of logging with better UX features

set -euo pipefail

# Run from project root (directory containing package.json / drizzle)
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# ---------- Load environment variables from .env file ----------
# Line-by-line export; strips surrounding quotes so KEY="value" works with psql
load_env_file() {
  local file="$1"
  while IFS= read -r line || [ -n "$line" ]; do
    [[ "$line" =~ ^#.*$ ]] && continue
    [[ "$line" =~ ^([A-Z_][A-Z0-9_]*)=\"(.*)\"$ ]] && { export "${BASH_REMATCH[1]}=${BASH_REMATCH[2]}"; continue; }
    [[ "$line" =~ ^([A-Z_][A-Z0-9_]*)='(.*)'$ ]] && { export "${BASH_REMATCH[1]}=${BASH_REMATCH[2]}"; continue; }
    [[ "$line" =~ ^([A-Z_][A-Z0-9_]*)=(.*)$ ]] && { export "${BASH_REMATCH[1]}=${BASH_REMATCH[2]}"; continue; }
  done < "$file"
}
if [ -f .env ]; then
  echo -e "${CYAN}Loading environment variables from .env file...${NC}"
  load_env_file .env
elif [ -f .env.local ]; then
  echo -e "${CYAN}Loading environment variables from .env.local file...${NC}"
  load_env_file .env.local
fi

# ---------- Configuration (override via env or export before running) ----------
: "${DATABASE_URL:?Error: DATABASE_URL must be set in .env file or environment}"
: "${MIGRATIONS_DIR:=./drizzle}"
: "${BACKUP_DIR:=./db_backups}"
: "${DRIZZLE_CONFIG:=./drizzle.config.ts}"
: "${PG_DUMP:=$(command -v pg_dump || true)}"
: "${DRIZZLE_CLI:=npx drizzle-kit}"
: "${CI:=false}"
: "${SKIP_BACKUP:=false}"

# Parse command line arguments
MODE="migrate"
AUTO_CONFIRM=false

while [[ $# -gt 0 ]]; do
  case $1 in
    --push)
      MODE="push"
      shift
      ;;
    --skip-backup)
      SKIP_BACKUP=true
      shift
      ;;
    -y|--yes)
      AUTO_CONFIRM=true
      shift
      ;;
    -h|--help)
      echo -e "${BLUE}Enhanced Safe Migration Script for Drizzle ORM${NC}"
      echo ""
      echo "Usage: $0 [OPTIONS]"
      echo ""
      echo "Options:"
      echo "  --push          Use db:push instead of db:migrate (direct schema sync)"
      echo "  --skip-backup   Skip automatic backup (NOT RECOMMENDED)"
      echo "  -y, --yes       Skip confirmation prompts"
      echo "  -h, --help      Show this help message"
      echo ""
      echo "Examples:"
      echo "  $0                    # Run migrations with backup and logging"
      echo "  $0 --push             # Push schema changes with backup"
      echo "  $0 --push -y          # Push schema changes without confirmation"
      echo ""
      echo "Environment Variables:"
      echo "  DATABASE_URL          PostgreSQL connection string (required)"
      echo "  MIGRATIONS_DIR        Directory containing migration files (default: ./drizzle)"
      echo "  BACKUP_DIR           Directory for backups (default: ./db_backups)"
      echo "  DRIZZLE_CONFIG       Drizzle config file (default: ./drizzle.config.ts)"
      echo "  CI                   Set to 'true' in CI environments"
      echo "  SKIP_BACKUP          Set to 'true' to skip backups"
      exit 0
      ;;
    *)
      echo -e "${RED}❌ ERROR: Unknown option: $1${NC}"
      echo "Use --help for usage information"
      exit 1
      ;;
  esac
done

# Create log file with timestamp
LOGFILE="./migration-logs/local/$(date +"%Y%m%d-%H%M%S")-$$-migrate.log"

mkdir -p "$BACKUP_DIR"
mkdir -p "$(dirname "$LOGFILE")"

# ---------- Helper functions ----------
print_header() {
  echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}" | tee -a "$LOGFILE"
  echo -e "${BLUE}║             Safe Migration Script          ║${NC}" | tee -a "$LOGFILE"
  echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}" | tee -a "$LOGFILE"
  echo "" | tee -a "$LOGFILE"
}

fail() {
  echo -e "${RED}❌ ERROR: $*${NC}" | tee -a "$LOGFILE" >&2
  exit 1
}

info() {
  echo -e "${BLUE}ℹ️  INFO: $*${NC}" | tee -a "$LOGFILE"
}

success() {
  echo -e "${GREEN}✅ SUCCESS: $*${NC}" | tee -a "$LOGFILE"
}

warning() {
  echo -e "${YELLOW}⚠️  WARNING: $*${NC}" | tee -a "$LOGFILE"
}

log_only() {
  echo "LOG: $*" >> "$LOGFILE"
}

# Function to ask for confirmation
confirm() {
  if [ "$AUTO_CONFIRM" = true ] || [ "$CI" = true ]; then
    return 0
  fi
  
  read -r -p "$(echo -e ${YELLOW}$1${NC}) [y/N]: " response
  case "$response" in
    [yY][eE][sS]|[yY]) 
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

# Function to verify database connection
verify_connection() {
  info "Verifying database connection..."
  local url_redacted
  url_redacted="$(echo "$DATABASE_URL" | sed -E 's/:([^:@]+)@/:***@/')"
  if psql "$DATABASE_URL" -c "SELECT 1" > /dev/null 2>&1; then
    success "Database connection verified"
    return 0
  else
    echo -e "${RED}❌ ERROR: Cannot connect to database.${NC}"
    echo "  DATABASE_URL (redacted): $url_redacted"
    echo "  Project root: $PROJECT_ROOT"
    echo "  .env used: $PROJECT_ROOT/.env"
    if ! command -v pg_isready > /dev/null 2>&1; then
      echo "  Tip: Install PostgreSQL client (pg_isready) to check server status."
    else
      local host port
      host=$(echo "$DATABASE_URL" | sed -n 's/.*@\([^:\/]*\):.*/\1/p')
      port=$(echo "$DATABASE_URL" | sed -n 's/.*:\([0-9]*\)\/.*/\1/p')
      echo "  pg_isready -h ${host:-localhost} -p ${port:-5432}: $(pg_isready -h "${host:-localhost}" -p "${port:-5432}" 2>&1 || true)"
    fi
    echo "  Start PostgreSQL: brew services start postgresql@15  (macOS Homebrew)"
    exit 1
  fi
}

# Function to show database info
show_db_info() {
  # Parse DATABASE_URL to get connection details
  DB_USER=$(echo $DATABASE_URL | sed -n 's/.*:\/\/\([^:]*\):.*/\1/p' || echo "unknown")
  DB_HOST=$(echo $DATABASE_URL | sed -n 's/.*@\([^:]*\):.*/\1/p' || echo "unknown")
  DB_PORT=$(echo $DATABASE_URL | sed -n 's/.*:\([0-9]*\)\/.*/\1/p' || echo "unknown")
  DB_NAME=$(echo $DATABASE_URL | sed -n 's/.*\/\([^?]*\).*/\1/p' || echo "unknown")
  
  info "Database Information:"
  echo "  Host: $DB_HOST" | tee -a "$LOGFILE"
  echo "  Port: $DB_PORT" | tee -a "$LOGFILE"
  echo "  Database: $DB_NAME" | tee -a "$LOGFILE"
  echo "  User: $DB_USER" | tee -a "$LOGFILE"
  echo "" | tee -a "$LOGFILE"
}

# Function to check for pending migrations
check_pending_migrations() {
  if [ ! -d "$MIGRATIONS_DIR" ]; then
    fail "Migrations directory not found: $MIGRATIONS_DIR"
  fi
  
  MIGRATION_COUNT=$(find "$MIGRATIONS_DIR" -name "*.sql" -type f | wc -l | tr -d ' ')
  
  if [ "$MIGRATION_COUNT" -eq 0 ]; then
    warning "No migration files found in $MIGRATIONS_DIR"
    return 1
  fi
  
  info "Found $MIGRATION_COUNT migration file(s) in $MIGRATIONS_DIR"
  
  # Show recent migrations
  echo -e "${CYAN}Recent migration files:${NC}" | tee -a "$LOGFILE"
  find "$MIGRATIONS_DIR" -name "*.sql" -type f -print0 | xargs -0 ls -lht | head -5 | awk '{print "  📄 " $9 " (" $5 ")"}' | tee -a "$LOGFILE"
  echo "" | tee -a "$LOGFILE"
  
  return 0
}

# ---------- Main script execution ----------
print_header

echo "--- Enhanced Drizzle safe migration started: $(date +"%Y-%m-%dT%H:%M:%S%z") ---" | tee -a "$LOGFILE"
log_only "Script arguments: $*"
log_only "Mode: $MODE"
log_only "Auto confirm: $AUTO_CONFIRM"
log_only "Skip backup: $SKIP_BACKUP"

# Verify database connection
verify_connection

# Show database info
show_db_info

# ---------- 1) Ensure pg_dump available for backups (unless skipped) ----------
if [ "$SKIP_BACKUP" = "false" ]; then
  if [ -z "$PG_DUMP" ]; then
    fail "pg_dump not found in PATH. Install PostgreSQL client tools or set --skip-backup to proceed without backup."
  fi
  info "pg_dump found: $PG_DUMP"
else
  warning "Backup will be skipped (NOT RECOMMENDED for production)"
fi

# ---------- 2) Create a backup of the database before running migrations ----------
if [ "$SKIP_BACKUP" = "false" ]; then
  BACKUP_FILE="$BACKUP_DIR/backup-$(date +"%Y%m%d-%H%M%S").sql.gz"
  info "Creating compressed DB backup to $BACKUP_FILE ..."
  
  # Validate DATABASE_URL format
  if ! echo "$DATABASE_URL" | grep -qE "^postgres(ql)?://"; then
    fail "DATABASE_URL doesn't look like a postgres URL: Please check your configuration."
  fi

  # Create backup with compression
  if ! $PG_DUMP --dbname="$DATABASE_URL" --no-owner --no-acl -F p 2>>"$LOGFILE" | gzip > "$BACKUP_FILE"; then
    fail "pg_dump FAILED — backup unsuccessful. Aborting migrations."
  fi
  
  BACKUP_SIZE=$(du -h "$BACKUP_FILE" | cut -f1)
  success "Backup completed: $BACKUP_FILE ($BACKUP_SIZE)"
  log_only "Backup file: $BACKUP_FILE"
else
  info "Skipping DB backup per configuration"
  BACKUP_FILE=""
fi

# ---------- 3) Check migrations and get confirmation ----------
if [ "$MODE" = "migrate" ]; then
  info "Mode: Migration (db:migrate) - Will apply pending migrations with tracking"
  
  if check_pending_migrations; then
    if ! confirm "Proceed with running migrations?"; then
      info "Migration cancelled by user"
      exit 0
    fi
  else
    warning "No migrations to apply"
    info "To generate a new migration: $DRIZZLE_CLI generate"
    exit 0
  fi
else
  info "Mode: Schema Push (db:push) - Will sync schema directly without migration tracking"
  warning "This will synchronize your schema directly without migration history"
  
  if ! confirm "Proceed with schema push?"; then
    info "Schema push cancelled by user"
    exit 0
  fi
fi

# ---------- 4) Run drizzle-kit command ----------
if [ "$MODE" = "migrate" ]; then
  info "Running drizzle-kit migrate (config: $DRIZZLE_CONFIG)..."
  log_only "Command: NO_COLOR=1 $DRIZZLE_CLI migrate --config $DRIZZLE_CONFIG"
  # NO_COLOR reduces spinner noise; || true avoids set -e exiting before we read PIPESTATUS
  NO_COLOR=1 $DRIZZLE_CLI migrate --config "$DRIZZLE_CONFIG" 2>&1 | tee -a "$LOGFILE" || true
  migrate_exit="${PIPESTATUS[0]}"
  if [ "$migrate_exit" -eq 0 ]; then
    success "Migrations applied successfully"
  else
    fail "drizzle-kit migrate failed (exit $migrate_exit). Check $LOGFILE for details. Consider restoring from backup: $BACKUP_FILE"
  fi
else
  info "Running drizzle-kit push (config: $DRIZZLE_CONFIG)..."
  log_only "Command: NO_COLOR=1 $DRIZZLE_CLI push --config $DRIZZLE_CONFIG"
  NO_COLOR=1 $DRIZZLE_CLI push --config "$DRIZZLE_CONFIG" 2>&1 | tee -a "$LOGFILE" || true
  push_exit="${PIPESTATUS[0]}"
  if [ "$push_exit" -eq 0 ]; then
    success "Schema push completed successfully"
  else
    fail "drizzle-kit push failed (exit $push_exit). Check $LOGFILE for details. Consider restoring from backup: $BACKUP_FILE"
  fi
fi

# ---------- 5) Show applied migration summary (from __drizzle_migrations) ----------
if [ "$MODE" = "migrate" ]; then
  info "Querying latest applied migrations from __drizzle_migrations table:"
  
  if command -v psql >/dev/null 2>&1; then
    if psql "$DATABASE_URL" -Atc "SELECT id, hash, created_at FROM public.__drizzle_migrations ORDER BY created_at DESC LIMIT 10;" 2>/dev/null | tee -a "$LOGFILE"; then
      log_only "Successfully queried migrations table"
    else
      warning "Could not query __drizzle_migrations table. It may not exist yet or have a different schema."
    fi
  else
    warning "psql not available; cannot query __drizzle_migrations. Install psql for migration status."
  fi
fi

# ---------- 6) Final summary ----------
echo "" | tee -a "$LOGFILE"
success "🎉 All operations completed successfully!"

if [ -n "$BACKUP_FILE" ]; then
  info "Backup saved at: $BACKUP_FILE"
  info "To restore if needed: gunzip -c $BACKUP_FILE | psql \$DATABASE_URL"
fi

info "Full log saved to: $LOGFILE"
info "Migration script finished: $(date +"%Y-%m-%dT%H:%M:%S%z")"

log_only "Script completed successfully"
exit 0
