---
name: rails-migration
description: Generate and validate Rails database migrations
allowed-tools:
  - Bash(bundle exec rails generate *)
  - Bash(bundle exec rails db:*)
  - Read
  - Edit
  - Glob
---

# Rails Migration Generator

Generate production-ready Rails migrations with proper indexing, foreign keys, and rollback support.

## Migration Types

### 1. Create Table
```bash
bundle exec rails generate model User email:string:uniq name:string company:references
```

### 2. Add Columns
```bash
bundle exec rails generate migration AddEmailVerifiedToUsers email_verified:boolean
```

### 3. Remove Columns
```bash
bundle exec rails generate migration RemoveAgeFromUsers age:integer
```

### 4. Add Foreign Key
```bash
bundle exec rails generate migration AddUserRefToPosts user:references
```

### 5. Add Index
```bash
bundle exec rails generate migration AddIndexToUsersEmail
```

### 6. Create Join Table
```bash
bundle exec rails generate migration CreateJoinTableUserRole user role
```

## Generation Steps

1. **Determine Migration Type**
   From user requirements, identify:
   - New model? Use `rails g model`
   - Schema change? Use `rails g migration`
   - Data migration? Create custom migration

2. **Generate Migration**
   Run appropriate generator command
   - Use descriptive names: `AddEmailVerificationToUsers`
   - Follow naming conventions for auto-generation

3. **Read Generated File**
   Always read `db/migrate/TIMESTAMP_migration_name.rb`

4. **Enhance Migration**
   Add missing elements:
   - **Indexes**: On foreign keys, frequently queried columns
   - **Null constraints**: `null: false` for required fields
   - **Default values**: `default: value`
   - **Foreign keys**: `add_foreign_key :table, :other_table`
   - **Reversible down blocks**: For complex changes
   - **UUID**: Use `id: :uuid` for primary keys

5. **Validate Migration**
   Check for:
   - [ ] Reversible (has proper `down` or uses reversible blocks)
   - [ ] Foreign keys indexed
   - [ ] Null constraints on required fields
   - [ ] Unique indexes where needed
   - [ ] No data manipulation in schema changes
   - [ ] Large table considerations (use `disable_ddl_transaction!` if needed)

6. **Run Migration**
   ```bash
   bundle exec rails db:migrate
   ```

7. **Verify**
   ```bash
   bundle exec rails db:migrate:status
   ```

## Enterprise Patterns

### UUID Primary Keys
```ruby
class CreateUsers < ActiveRecord::Migration[7.1]
  def change
    create_table :users, id: :uuid do |t|
      t.string :email, null: false
      t.string :name
      t.references :company, null: false, foreign_key: true, type: :uuid

      t.timestamps
    end

    add_index :users, :email, unique: true
  end
end
```

### Complex Reversible Migration
```ruby
class AddStatusToOrders < ActiveRecord::Migration[7.1]
  def up
    add_column :orders, :status, :string, default: 'pending', null: false
    add_index :orders, :status

    # Backfill existing data
    reversible do |dir|
      dir.up do
        execute "UPDATE orders SET status = 'completed' WHERE completed_at IS NOT NULL"
      end
    end
  end

  def down
    remove_index :orders, :status
    remove_column :orders, :status
  end
end
```

### Adding Composite Index
```ruby
class AddCompositeIndexToOrders < ActiveRecord::Migration[7.1]
  disable_ddl_transaction!  # For concurrent index creation

  def change
    add_index :orders, [:user_id, :created_at], algorithm: :concurrently
  end
end
```

### Data Migration (Separate)
```ruby
class BackfillUserRoles < ActiveRecord::Migration[7.1]
  def up
    User.where(role: nil).find_each do |user|
      user.update!(role: 'member')
    end
  end

  def down
    # Usually not reversible for data migrations
    raise ActiveRecord::IrreversibleMigration
  end
end
```

## Validation Checklist

After generating, verify:

- [ ] **Naming**: Clear, descriptive migration name
- [ ] **Indexes**: All foreign keys indexed
- [ ] **Foreign Keys**: Use `add_foreign_key` for referential integrity
- [ ] **Null Constraints**: `null: false` on required fields
- [ ] **Defaults**: Sensible default values
- [ ] **Unique Constraints**: Unique indexes where needed
- [ ] **Reversible**: Can be rolled back safely
- [ ] **Performance**: Large tables use `disable_ddl_transaction!` and `algorithm: :concurrently`
- [ ] **No Mixed Concerns**: Schema changes separate from data migrations
- [ ] **Type Matching**: UUID foreign keys reference UUID primary keys

## Common Patterns

### Adding a Reference
```ruby
# Good
add_reference :posts, :user, foreign_key: true, null: false, type: :uuid, index: true

# Avoid
add_column :posts, :user_id, :uuid  # Missing index and foreign key
```

### Removing a Column (Safe)
```ruby
def change
  # First deploy: ignore column (in model)
  # Second deploy: remove column
  remove_column :users, :legacy_field, :string
end
```

### Changing Column Type
```ruby
def up
  change_column :users, :age, :integer, using: 'age::integer'
end

def down
  change_column :users, :age, :string
end
```

## Example Output

```
Generated migration: db/migrate/20260206_add_email_verified_to_users.rb

Enhancements applied:
✓ Added null constraint
✓ Added default value
✓ Added index for query performance
✓ Verified reversibility

Migration content:

class AddEmailVerifiedToUsers < ActiveRecord::Migration[7.1]
  def change
    add_column :users, :email_verified, :boolean, default: false, null: false
    add_column :users, :email_verified_at, :datetime
    add_index :users, :email_verified
  end
end

Run migration:
  bundle exec rails db:migrate

Rollback if needed:
  bundle exec rails db:rollback
```

## Large Table Migrations

For tables with millions of rows:

```ruby
class AddIndexToLargeTable < ActiveRecord::Migration[7.1]
  disable_ddl_transaction!  # Required for concurrent operations

  def change
    # Add index without locking table
    add_index :large_table, :column, algorithm: :concurrently
  end
end
```

```ruby
class AddColumnToLargeTable < ActiveRecord::Migration[7.1]
  def change
    # Add column without default to avoid rewrite
    add_column :large_table, :new_column, :string

    # Then backfill in batches (separate migration or background job)
  end
end
```
