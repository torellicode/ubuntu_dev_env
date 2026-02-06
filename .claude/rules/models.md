---
paths:
  - "app/models/**/*.rb"
  - "spec/models/**/*_spec.rb"
---

# ActiveRecord Model Rules

## File Structure

Models must follow this exact order:

1. **Constants** - Class-level constants
2. **Associations** - belongs_to, has_many, has_one, has_and_belongs_to_many
3. **Enums** - enum definitions
4. **Validations** - validates, validate
5. **Callbacks** - before_*, after_*, around_*
6. **Scopes** - scope definitions
7. **Class methods** - def self.method_name
8. **Instance methods** - public methods
9. **Private methods** - private keyword, then private methods

## Associations

- **Always** define associations before validations
- Use `dependent:` option on has_many/has_one
  - `:destroy` - delete associated records
  - `:delete_all` - faster, skips callbacks
  - `:nullify` - set foreign key to NULL
  - `:restrict_with_error` - prevent deletion
- Use `inverse_of:` for bi-directional associations
- Use `optional: true` for belongs_to that can be nil (Rails 5+)

```ruby
class Post < ApplicationRecord
  belongs_to :user
  belongs_to :category, optional: true
  has_many :comments, dependent: :destroy
  has_many :tags, through: :post_tags
  has_one :featured_image, dependent: :destroy

  # For polymorphic
  has_many :attachments, as: :attachable
end
```

## Validations

- **Presence**: Always validate required fields
- **Uniqueness**: Add database index for uniqueness validations
- **Format**: Use built-in validators when possible
- **Custom**: Place complex validations in private methods

```ruby
class User < ApplicationRecord
  # Presence
  validates :email, :name, presence: true

  # Uniqueness with scope
  validates :email, uniqueness: { case_sensitive: false }
  validates :username, uniqueness: { scope: :company_id }

  # Format
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :phone, format: { with: /\A\d{10}\z/ }

  # Length
  validates :password, length: { minimum: 8, maximum: 128 }

  # Inclusion/Exclusion
  validates :role, inclusion: { in: ROLES }

  # Numericality
  validates :age, numericality: { greater_than: 0, less_than: 150 }

  # Custom
  validate :custom_validation_method

  private

  def custom_validation_method
    errors.add(:base, "Custom error") unless some_condition
  end
end
```

## Callbacks

- **Use sparingly** - callbacks can hide business logic
- **Avoid side effects** - don't make external API calls
- **Prefer** `after_commit` over `after_save` for async jobs
- **Order matters** - before callbacks run top to bottom

```ruby
class User < ApplicationRecord
  # Normalize data
  before_validation :normalize_email
  before_save :generate_auth_token

  # Trigger jobs after transaction commits
  after_commit :send_welcome_email, on: :create
  after_commit :reindex_search, on: :update

  private

  def normalize_email
    self.email = email.downcase.strip if email.present?
  end
end
```

## Scopes

- **Use scopes** for reusable queries
- **Chain scopes** for flexibility
- **Use lambdas** to defer evaluation
- **Active by default** - prefer explicit over implicit

```ruby
class Post < ApplicationRecord
  # Good scopes
  scope :published, -> { where(published: true) }
  scope :recent, -> { order(created_at: :desc) }
  scope :by_author, ->(author_id) { where(user_id: author_id) }
  scope :created_after, ->(date) { where('created_at > ?', date) }

  # Chainable
  # Post.published.recent.by_author(1)
end

# Usage in controllers
@posts = Post.published.recent.page(params[:page])
```

## Query Optimization

- **Prevent N+1**: Use `includes`, `preload`, `eager_load`
- **Select specific columns**: Use `select` when you don't need all fields
- **Use exists?**: For existence checks, not `count > 0`
- **Batch processing**: Use `find_each`, `in_batches` for large datasets

```ruby
# N+1 Prevention
posts = Post.includes(:user, :comments)  # 2 queries instead of N+1

# Select specific columns
users = User.select(:id, :email, :name)  # Only load needed columns

# Existence check
user.posts.exists?  # Better than user.posts.any?

# Batch processing
User.find_each(batch_size: 1000) do |user|
  # Process one user at a time
end
```

## UUID Primary Keys

Always use UUIDs for new tables:

```ruby
class CreateUsers < ActiveRecord::Migration[7.1]
  def change
    create_table :users, id: :uuid do |t|
      t.string :email
      t.timestamps
    end
  end
end
```

## Testing Requirements

Every model MUST have:

- Association tests
- Validation tests
- Scope tests
- Method tests (public methods only)

```ruby
RSpec.describe User, type: :model do
  describe 'associations' do
    it { should belong_to(:company) }
    it { should have_many(:posts) }
  end

  describe 'validations' do
    it { should validate_presence_of(:email) }
    it { should validate_uniqueness_of(:email).case_insensitive }
  end

  describe 'scopes' do
    describe '.active' do
      it 'returns only active users' do
        active = create(:user, active: true)
        inactive = create(:user, active: false)
        expect(User.active).to include(active)
        expect(User.active).not_to include(inactive)
      end
    end
  end

  describe '#admin?' do
    it 'returns true for admins' do
      admin = create(:user, :admin)
      expect(admin.admin?).to be true
    end
  end
end
```

## Anti-Patterns to Avoid

❌ **Fat models**: Keep models focused, extract to services
❌ **Conditional callbacks**: Use state machines instead
❌ **Business logic in callbacks**: Move to services
❌ **Default scopes**: Makes queries unpredictable
❌ **Updating attributes in callbacks**: Can cause infinite loops
❌ **External API calls in callbacks**: Use background jobs

## Best Practices

✅ Single responsibility
✅ Skinny models, use services for complex logic
✅ Explicit over implicit
✅ DRY with scopes and concerns
✅ Consistent naming conventions
✅ Database constraints match validations
✅ Indexes on foreign keys and queried columns
