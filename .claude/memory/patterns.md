# Rails Pattern Library

Quick reference for common Rails enterprise patterns. Update this file as you discover new patterns in your projects.

## Service Objects

**Purpose**: Extract complex business logic from controllers/models

**Structure**:
```ruby
# app/services/namespace/action_service.rb
module Users
  class CreateService
    def initialize(params, current_user: nil)
      @params = params
      @current_user = current_user
    end

    def call
      ApplicationRecord.transaction do
        # Business logic here
        Result.success(result)
      end
    rescue => e
      Result.failure(e.message)
    end

    private

    attr_reader :params, :current_user
  end
end
```

**Usage**: `Users::CreateService.new(params, current_user: user).call`

## Query Objects

**Purpose**: Encapsulate complex ActiveRecord queries

**Structure**:
```ruby
# app/queries/model_query.rb
class PostsQuery
  def initialize(relation = Post.all)
    @relation = relation
  end

  def published
    @relation = @relation.where(published: true)
    self
  end

  def call
    @relation
  end
end
```

**Usage**: `PostsQuery.new.published.call`

## Form Objects

**Purpose**: Handle complex form validations and multi-model operations

**Structure**:
```ruby
# app/forms/action_form.rb
class RegistrationForm
  include ActiveModel::Model

  attr_accessor :email, :password, :company_name

  validates :email, :password, :company_name, presence: true

  def save
    return false unless valid?

    ApplicationRecord.transaction do
      # Create multiple models
      true
    end
  end
end
```

## Presenters/Decorators

**Purpose**: Separate view logic from models

**Structure**:
```ruby
# app/presenters/model_presenter.rb
class UserPresenter < SimpleDelegator
  def full_name
    "#{first_name} #{last_name}"
  end

  def formatted_date
    created_at.strftime("%B %d, %Y")
  end
end
```

**Usage**: `@user = UserPresenter.new(User.find(id))`

## Policy Objects (Pundit)

**Purpose**: Centralize authorization logic

**Structure**:
```ruby
# app/policies/model_policy.rb
class PostPolicy
  def initialize(user, post)
    @user = user
    @post = post
  end

  def update?
    @user == @post.author || @user.admin?
  end
end
```

**Usage**: `authorize @post` in controller

## Background Jobs

**Purpose**: Async processing with Sidekiq

**Structure**:
```ruby
# app/jobs/action_job.rb
class SendEmailJob
  include Sidekiq::Job

  sidekiq_options retry: 3, queue: :default

  def perform(user_id, email_type)
    user = User.find(user_id)
    # Process job
  end
end
```

**Usage**: `SendEmailJob.perform_async(user.id, :welcome)`

## API Serializers

**Purpose**: Format JSON responses

**Structure**:
```ruby
# app/serializers/model_serializer.rb
class UserSerializer
  def initialize(user)
    @user = user
  end

  def as_json
    {
      id: @user.id,
      email: @user.email,
      name: @user.name,
      created_at: @user.created_at
    }
  end
end
```

**Usage**: `render json: UserSerializer.new(@user).as_json`

## Result Object

**Purpose**: Standardized return values from services

**Structure**:
```ruby
# lib/result.rb
class Result
  def self.success(value)
    new(success: true, value: value)
  end

  def self.failure(errors)
    new(success: false, errors: errors)
  end

  def initialize(success:, value: nil, errors: nil)
    @success = success
    @value = value
    @errors = errors
  end

  def success?
    @success
  end

  def failure?
    !@success
  end

  attr_reader :value, :errors
end
```

## Common Scopes

```ruby
# In models
scope :active, -> { where(active: true) }
scope :recent, -> { order(created_at: :desc) }
scope :published, -> { where(published: true) }
scope :by_date, ->(date) { where(created_at: date.all_day) }
scope :search, ->(query) { where('name ILIKE ?', "%#{query}%") }
```

## Performance Patterns

### N+1 Prevention
```ruby
# Eager loading
posts = Post.includes(:user, :comments)

# Preload (separate queries)
posts = Post.preload(:user)

# Eager load (LEFT JOIN)
posts = Post.eager_load(:user)
```

### Counter Cache
```ruby
# In migration
add_column :users, :posts_count, :integer, default: 0, null: false

# In model
class Post < ApplicationRecord
  belongs_to :user, counter_cache: true
end

# Usage
user.posts_count  # No query!
```

### Batch Processing
```ruby
# Process in batches
User.find_each(batch_size: 1000) do |user|
  # Process one at a time
end

# Or get batches
User.in_batches(of: 1000) do |batch|
  # Process batch
end
```

## Testing Patterns

### Model Specs
```ruby
RSpec.describe User do
  describe 'associations' do
    it { should have_many(:posts) }
  end

  describe 'validations' do
    it { should validate_presence_of(:email) }
  end
end
```

### Request Specs
```ruby
RSpec.describe 'Api::Users' do
  describe 'POST /api/users' do
    it 'creates a user' do
      post '/api/users', params: { user: attributes }
      expect(response).to have_http_status(:created)
    end
  end
end
```

### Factories
```ruby
FactoryBot.define do
  factory :user do
    email { Faker::Internet.email }
    name { Faker::Name.name }

    trait :admin do
      role { 'admin' }
    end
  end
end
```

## Remember

- Keep this file updated with project-specific patterns
- Add examples from your actual codebase
- Document "why" for non-obvious patterns
- Include performance considerations
- Note security implications
