---
name: rails-generate
description: Generate Rails components with enterprise patterns
allowed-tools:
  - Bash(bundle exec rails generate *)
  - Read
  - Edit
  - Write
---

# Rails Generator Suite

Generate enterprise-ready Rails components following best practices and architectural patterns.

## Available Generators

### 1. Model
```bash
bundle exec rails g model User email:string name:string company:references
```

**Post-generation enhancements:**
- Add validations
- Add scopes
- Add associations
- Generate RSpec tests
- Create factory

### 2. Controller
```bash
bundle exec rails g controller Users index show create update destroy
```

**Post-generation enhancements:**
- Add authorization (Pundit)
- Add error handling
- Keep actions under 15 lines
- Generate request specs

### 3. Service Object
```bash
# Custom - create manually
mkdir -p app/services/users
touch app/services/users/create_service.rb
```

### 4. Scaffold (API)
```bash
bundle exec rails g scaffold User email:string name:string --api
```

### 5. Mailer
```bash
bundle exec rails g mailer User welcome password_reset
```

### 6. Job
```bash
bundle exec rails g job SendEmail
```

### 7. Channel (ActionCable)
```bash
bundle exec rails g channel Chat
```

## Generation Workflow

1. **Generate Base Component**
   Run appropriate Rails generator

2. **Read Generated Files**
   Review all created files

3. **Apply Enterprise Patterns**
   Based on component type:

   **For Models:**
   - Add comprehensive validations
   - Add proper associations
   - Add scopes for common queries
   - Structure: constants, associations, validations, callbacks, scopes, methods
   - Generate factory with traits
   - Generate RSpec tests

   **For Controllers:**
   - Add before_action for authentication
   - Add authorization with Pundit
   - Extract business logic to services
   - Consistent error responses
   - Generate request specs

   **For Service Objects:**
   - Initialize with params and dependencies
   - Single `call` method
   - Return result object (success/failure)
   - Wrap in transaction
   - Generate RSpec tests

   **For Jobs:**
   - Add retry logic
   - Add error handling
   - Keep idempotent
   - Log important events
   - Generate RSpec tests

4. **Generate Tests**
   Create comprehensive test coverage:
   - Model specs: validations, associations, methods
   - Request specs: all HTTP methods and status codes
   - Service specs: success and failure cases
   - Job specs: execution and error handling

5. **Generate Factory**
   Create FactoryBot factory with traits

6. **Update Routes** (if needed)
   Add/modify routes in `config/routes.rb`

## Examples

### Enterprise Model Generation

**Command:**
```bash
bundle exec rails g model User email:string:uniq name:string role:string company:references
```

**Enhancements:**

```ruby
# app/models/user.rb
class User < ApplicationRecord
  # Constants
  ROLES = %w[admin member guest].freeze

  # Associations
  belongs_to :company
  has_many :posts, dependent: :destroy

  # Validations
  validates :email, presence: true, uniqueness: { case_sensitive: false }
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :role, inclusion: { in: ROLES }
  validates :name, presence: true

  # Callbacks
  before_save :normalize_email
  after_create :send_welcome_email

  # Scopes
  scope :active, -> { where(active: true) }
  scope :admins, -> { where(role: 'admin') }
  scope :recent, -> { order(created_at: :desc) }

  # Class methods
  def self.search(query)
    where('email ILIKE ? OR name ILIKE ?', "%#{query}%", "%#{query}%")
  end

  # Instance methods
  def admin?
    role == 'admin'
  end

  private

  def normalize_email
    self.email = email.downcase.strip
  end

  def send_welcome_email
    UserMailer.welcome(self).deliver_later
  end
end
```

**Factory:**
```ruby
# spec/factories/users.rb
FactoryBot.define do
  factory :user do
    email { Faker::Internet.email }
    name { Faker::Name.name }
    role { 'member' }
    company

    trait :admin do
      role { 'admin' }
    end

    trait :guest do
      role { 'guest' }
    end
  end
end
```

**Tests:**
```ruby
# spec/models/user_spec.rb
require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'associations' do
    it { should belong_to(:company) }
    it { should have_many(:posts).dependent(:destroy) }
  end

  describe 'validations' do
    it { should validate_presence_of(:email) }
    it { should validate_presence_of(:name) }
    it { should validate_uniqueness_of(:email).case_insensitive }
    it { should validate_inclusion_of(:role).in_array(User::ROLES) }
  end

  describe 'scopes' do
    let!(:active_user) { create(:user, active: true) }
    let!(:inactive_user) { create(:user, active: false) }

    it 'returns only active users' do
      expect(User.active).to include(active_user)
      expect(User.active).not_to include(inactive_user)
    end
  end

  describe '#admin?' do
    it 'returns true for admin users' do
      user = create(:user, :admin)
      expect(user.admin?).to be true
    end

    it 'returns false for non-admin users' do
      user = create(:user)
      expect(user.admin?).to be false
    end
  end

  describe 'callbacks' do
    it 'normalizes email before save' do
      user = create(:user, email: 'TEST@EXAMPLE.COM')
      expect(user.email).to eq('test@example.com')
    end
  end
end
```

### Enterprise Controller Generation

**Command:**
```bash
bundle exec rails g controller Api::Users index show create update destroy
```

**Enhancements:**

```ruby
# app/controllers/api/users_controller.rb
module Api
  class UsersController < ApplicationController
    before_action :authenticate_user!
    before_action :set_user, only: [:show, :update, :destroy]
    before_action :authorize_user, only: [:update, :destroy]

    def index
      @users = User.active.page(params[:page])
      render json: @users, status: :ok
    end

    def show
      render json: @user, status: :ok
    end

    def create
      result = Users::CreateService.new(user_params, current_user: current_user).call

      if result.success?
        render json: result.value, status: :created
      else
        render json: { errors: result.errors }, status: :unprocessable_entity
      end
    end

    def update
      if @user.update(user_params)
        render json: @user, status: :ok
      else
        render json: { errors: @user.errors }, status: :unprocessable_entity
      end
    end

    def destroy
      @user.destroy
      head :no_content
    end

    private

    def set_user
      @user = User.find(params[:id])
    rescue ActiveRecord::RecordNotFound
      render json: { error: 'User not found' }, status: :not_found
    end

    def authorize_user
      authorize @user  # Pundit
    end

    def user_params
      params.require(:user).permit(:email, :name, :role)
    end
  end
end
```

**Service Object:**
```ruby
# app/services/users/create_service.rb
module Users
  class CreateService
    def initialize(params, current_user:)
      @params = params
      @current_user = current_user
    end

    def call
      ApplicationRecord.transaction do
        user = User.create!(@params)
        UserMailer.welcome(user).deliver_later
        Result.success(user)
      end
    rescue ActiveRecord::RecordInvalid => e
      Result.failure(e.record.errors)
    end

    private

    attr_reader :params, :current_user
  end
end

# lib/result.rb (utility class)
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

**Request Specs:**
```ruby
# spec/requests/api/users_spec.rb
require 'rails_helper'

RSpec.describe 'Api::Users', type: :request do
  let(:user) { create(:user) }
  let(:headers) { { 'Authorization' => "Bearer #{user.auth_token}" } }

  describe 'GET /api/users' do
    it 'returns users' do
      create_list(:user, 3)
      get '/api/users', headers: headers

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body).size).to eq(4) # 3 + authenticated user
    end
  end

  describe 'POST /api/users' do
    context 'with valid params' do
      let(:valid_params) { { user: { email: 'new@example.com', name: 'New User' } } }

      it 'creates a user' do
        expect {
          post '/api/users', params: valid_params, headers: headers
        }.to change(User, :count).by(1)

        expect(response).to have_http_status(:created)
      end
    end

    context 'with invalid params' do
      let(:invalid_params) { { user: { email: 'invalid' } } }

      it 'returns errors' do
        post '/api/users', params: invalid_params, headers: headers

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)).to have_key('errors')
      end
    end
  end
end
```

## Output Summary

After generation, provide:

1. **Files Created**
   - List all generated files with paths
   - Highlight key files

2. **Enhancements Applied**
   - Validations added
   - Associations configured
   - Authorization implemented
   - Tests created

3. **Next Steps**
   - Update routes (if needed)
   - Run migrations (if model)
   - Run tests
   - Additional configuration needed

4. **Example Usage**
   - Code examples for using the component
   - API endpoints (if controller)
   - How to call service objects
