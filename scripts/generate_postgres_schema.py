#!/usr/bin/env python3
"""
Generate PostgreSQL schema from SQLAlchemy models.
Run: python scripts/generate_postgres_schema.py
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))

from sqlalchemy import inspect
from sqlalchemy.orm import class_mapper

import app.modules  # This imports all modules and registers models
from app.database import Base


def get_postgres_type(sa_type):
    """Convert SQLAlchemy type to PostgreSQL type."""
    type_str = str(sa_type).upper()

    if 'VARCHAR' in type_str or 'STRING' in type_str:
        if '(' in type_str:
            return 'TEXT'
        return 'TEXT'
    elif 'INTEGER' in type_str or 'INT' in type_str:
        return 'INTEGER'
    elif 'BIGINT' in type_str:
        return 'BIGINT'
    elif 'FLOAT' in type_str or 'REAL' in type_str or 'NUMERIC' in type_str or 'DECIMAL' in type_str:
        return 'NUMERIC'
    elif 'BOOLEAN' in type_str:
        return 'BOOLEAN'
    elif 'JSON' in type_str or 'JSONB' in type_str:
        return 'JSONB'
    elif 'DATETIME' in type_str or 'TIMESTAMP' in type_str:
        return 'TIMESTAMPTZ'
    elif 'UUID' in type_str or 'GUID' in type_str:
        return 'UUID'
    elif 'TEXT' in type_str:
        return 'TEXT'
    elif 'LARGEBINARY' in type_str or 'BLOB' in type_str or 'BYTEA' in type_str:
        return 'BYTEA'
    return 'TEXT'


def generate_table_ddl(model_class):
    """Generate DDL for a single table."""
    try:
        mapper = class_mapper(model_class)
        if mapper is None:
            return None

        table = mapper.local_table
        table_name = table.name

        columns_ddl = []
        pk_columns = []

        for column in table.columns:
            col_name = column.name
            pg_type = get_postgres_type(column.type)

            # Skip if it's a server-generated column we'll handle separately
            if column.name in ('created_at', 'updated_at'):
                continue

            nullable = 'NOT NULL' if not column.nullable else ''

            # Handle default
            default = ''
            if column.default is not None:
                if hasattr(column.default, 'arg'):
                    default_val = column.default.arg
                    if default_val is not None:
                        if isinstance(default_val, str):
                            default = f" DEFAULT '{default_val}'"
                        else:
                            default = f" DEFAULT {default_val}"

            columns_ddl.append(f"    {col_name} {pg_type}{default} {nullable}".strip())

            if column.primary_key:
                pk_columns.append(col_name)

        # Build DDL
        lines = [f"CREATE TABLE IF NOT EXISTS {table_name} ("]
        lines.append("    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),")
        lines.append("    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),")
        lines.append("    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),")
        lines.extend(columns_ddl)
        lines.append(");")

        return "\n".join(lines) + "\n"

    except Exception as e:
        print(f"Warning: Could not process {model_class.__name__}: {e}", file=sys.stderr)
        return None


def generate_rls_policies(table_name, user_id_col='user_id'):
    """Generate RLS policies for a table."""
    return f"""
-- RLS for {table_name}
ALTER TABLE {table_name} ENABLE ROW LEVEL SECURITY;

CREATE POLICY "{table_name}_select" ON {table_name}
    FOR SELECT USING (auth.uid() = {user_id_col});

CREATE POLICY "{table_name}_insert" ON {table_name}
    FOR INSERT WITH CHECK (auth.uid() = {user_id_col});

CREATE POLICY "{table_name}_update" ON {table_name}
    FOR UPDATE USING (auth.uid() = {user_id_col}) WITH CHECK (auth.uid() = {user_id_col});

CREATE POLICY "{table_name}_delete" ON {table_name}
    FOR DELETE USING (auth.uid() = {user_id_col});
"""


def main():
    # Get all model classes from the Base registry
    model_classes = []
    for mapper in Base.registry.mappers:
        model_class = mapper.class_
        if model_class not in (Base,):
            model_classes.append(model_class)

    schema = """-- Construction Estimator AI - PostgreSQL Schema
-- Generated from SQLAlchemy models
-- PostgreSQL 14+

-- Enable extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "citext";

-- Supabase auth functions (for RLS)
-- Note: These assume Supabase Auth is enabled

"""
    for model_class in model_classes:
        ddl = generate_table_ddl(model_class)
        if ddl:
            schema += ddl
            schema += "\n"

    # Add core indexes
    schema += """
-- Indexes for common queries
CREATE INDEX IF NOT EXISTS ix_users_email ON oe_users_user (email);
CREATE INDEX IF NOT EXISTS ix_projects_org_id ON oe_projects_project (org_id);
CREATE INDEX IF NOT EXISTS ix_projects_name ON oe_projects_project (name);
CREATE INDEX IF NOT EXISTS ix_tasks_project_id ON oe_tasks_task (project_id);
CREATE INDEX IF NOT EXISTS ix_documents_project_id ON oe_documents_document (project_id);
CREATE INDEX IF NOT EXISTS ix_boq_items_project_id ON oe_boq_item (project_id);
CREATE INDEX IF NOT EXISTS ix_contacts_org_id ON oe_contacts_contact (org_id);

-- Updated_at auto-update function
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

"""
    # Add triggers for core tables
    core_tables = [
        'oe_users_user', 'oe_projects_project', 'oe_tasks_task',
        'oe_documents_document', 'oe_boq_item', 'oe_contacts_contact'
    ]
    for table in core_tables:
        schema += f"""
DROP TRIGGER IF EXISTS update_{table}_updated_at ON {table};
CREATE TRIGGER update_{table}_updated_at
    BEFORE UPDATE ON {table}
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
"""

    # Save schema
    output_path = Path(__file__).parent.parent / "supabase_schema.sql"
    output_path.write_text(schema)
    print(f"Generated schema: {output_path}")
    print(f"Tables: {len(model_classes)}")


if __name__ == "__main__":
    main()