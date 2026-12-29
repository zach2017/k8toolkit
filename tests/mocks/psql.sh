#!/bin/bash
# ---------------------------------------------------------------------------
# Mock of psql for unit tests (called by tests/mocks/pexec.sh). It reads the
# SQL from standard input, records the call (arguments and SQL separately, so
# tests can check that secrets only travel in the SQL stream) and prints
# canned, TAB-separated answers for the queries the toolkit sends.
# ---------------------------------------------------------------------------
D="${TK_MOCK_DIR:-/tmp/tk-mock}"; mkdir -p "$D"
sql="$(cat)"
printf '%s\n' "$*" >> "$D/psql-args.log"
printf '%s\n---\n' "$sql" >> "$D/psql-sql.log"
db=""; for a in "$@"; do case "$a" in --dbname=*) db="${a#--dbname=}" ;; esac; done
case "$db" in no_such_db) echo 'psql: error: connection to server on socket "/var/run/postgresql/.s.PGSQL.5432" failed: FATAL:  database "no_such_db" does not exist' >&2; exit 2 ;; esac
T="$(printf '\t')"
case "$sql" in
  *"SELECT 1 FROM pg_database"*) case " $* " in *" db=keycloak "*|*" db=postgres "*|*" db=existing "*) printf '1\n' ;; esac ;;
  *"SELECT 1 FROM pg_roles"*) case " $* " in *" role=keycloak "*|*" role=postgres "*) printf '1\n' ;; esac ;;
  *pg_stat_activity*) printf 'keycloak%skeycloak%s10.244.0.12%sidle%s2026-12-28 10:00:00+00\nkeycloak%skeycloak%s10.244.0.12%sactive%s2026-12-28 10:05:00+00\n' "$T" "$T" "$T" "$T" "$T" "$T" "$T" "$T" ;;
  *pg_database_size*|*pg_database*) printf 'keycloak%skeycloak%s12 MB\npostgres%spostgres%s7 MB\n' "$T" "$T" "$T" "$T" ;;
  *pg_roles*) printf 'keycloak%st%sf\npostgres%st%st\n' "$T" "$T" "$T" "$T" ;;
  *max_connections*) printf '100\n' ;;
  *"version()"*) printf 'PostgreSQL 18.7 on x86_64-pc-linux-gnu\n' ;;
  *"SELECT 1"*) printf '1\n' ;;
  *"CREATE DATABASE"*) case "$*" in *"db=existing"*) echo 'ERROR:  database "existing" already exists' >&2; exit 3 ;; esac ;;
  *) : ;;
esac
exit 0
