---
paths:
  - "app/controllers/**/*.rb"
  - "spec/requests/**/*_spec.rb"
  - "spec/controllers/**/*_spec.rb"
---

# Controller Rules

## Maximum Complexity

- **15 lines per action** maximum
- **Extract to services** if more complex
- **One responsibility** per action

## RESTful Actions

Stick to standard REST actions:

- `index` - List resources
- `show` - Display single resource
- `new` - Show form for new resource (HTML only)
- `create` - Create new resource
- `edit` - Show form to edit resource (HTML only)
- `update` - Update existing resource
- `destroy` - Delete resource

For custom actions, use member/collection routes:

```ruby
# config/routes.rb
resources :posts do
  member do
    post :publish
    delete :archive
  end

  collection do
    get :search
  end
end
```

## Standard Controller Structure

```ruby
class PostsController < ApplicationController
  # Callbacks first
  before_action :authenticate_user!
  before_action :set_post, only: [:show, :update, :destroy]
  before_action :authorize_post, only: [:update, :destroy]

  # Actions in REST order
  def index
    @posts = PostsQuery.new(current_user.posts).call
    render json: @posts
  end

  def show
    render json: @post
  end

  def create
    result = Posts::CreateService.new(post_params, current_user).call

    if result.success?
      render json: result.value, status: :created
    else
      render json: { errors: result.errors }, status: :unprocessable_entity
    end
  end

  def update
    if @post.update(post_params)
      render json: @post
    else
      render json: { errors: @post.errors }, status: :unprocessable_entity
    end
  end

  def destroy
    @post.destroy
    head :no_content
  end

  private

  # Private methods at bottom
  def set_post
    @post = Post.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Post not found' }, status: :not_found
  end

  def authorize_post
    authorize @post  # Pundit
  end

  def post_params
    params.require(:post).permit(:title, :body, :published)
  end
end
```

## Authentication & Authorization

### Authentication (before_action)
```ruby
class ApplicationController < ActionController::API
  before_action :authenticate_user!

  private

  def authenticate_user!
    token = request.headers['Authorization']&.split(' ')&.last
    @current_user = User.find_by(auth_token: token)

    render json: { error: 'Unauthorized' }, status: :unauthorized unless @current_user
  end

  attr_reader :current_user
end
```

### Authorization (Pundit)
```ruby
class PostsController < ApplicationController
  def update
    @post = Post.find(params[:id])
    authorize @post  # Calls PostPolicy#update?

    if @post.update(post_params)
      render json: @post
    else
      render json: { errors: @post.errors }, status: :unprocessable_entity
    end
  end
end

# app/policies/post_policy.rb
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

## Error Handling

### Consistent Error Responses

```ruby
class ApplicationController < ActionController::API
  rescue_from ActiveRecord::RecordNotFound, with: :record_not_found
  rescue_from ActiveRecord::RecordInvalid, with: :record_invalid
  rescue_from Pundit::NotAuthorizedError, with: :not_authorized

  private

  def record_not_found
    render json: { error: 'Resource not found' }, status: :not_found
  end

  def record_invalid(exception)
    render json: { errors: exception.record.errors }, status: :unprocessable_entity
  end

  def not_authorized
    render json: { error: 'Not authorized' }, status: :forbidden
  end
end
```

## Strong Parameters

Always use strong parameters:

```ruby
private

def user_params
  params.require(:user).permit(:email, :name, :bio)
end

# Nested attributes
def post_params
  params.require(:post).permit(
    :title,
    :body,
    tag_ids: [],
    comments_attributes: [:id, :body, :_destroy]
  )
end

# Conditional permissions
def post_params
  permitted = [:title, :body]
  permitted << :published if current_user.admin?
  params.require(:post).permit(permitted)
end
```

## HTTP Status Codes

Use appropriate status codes:

- `200 OK` - Successful GET, PUT, PATCH, DELETE
- `201 Created` - Successful POST
- `204 No Content` - Successful DELETE with no response body
- `400 Bad Request` - Invalid request format
- `401 Unauthorized` - Authentication required
- `403 Forbidden` - Authentication valid but no permission
- `404 Not Found` - Resource doesn't exist
- `422 Unprocessable Entity` - Validation errors
- `500 Internal Server Error` - Server error

```ruby
# Success
render json: @post, status: :ok  # 200
render json: @post, status: :created  # 201
head :no_content  # 204

# Errors
render json: { error: 'Bad request' }, status: :bad_request  # 400
render json: { error: 'Unauthorized' }, status: :unauthorized  # 401
render json: { error: 'Forbidden' }, status: :forbidden  # 403
render json: { error: 'Not found' }, status: :not_found  # 404
render json: { errors: @post.errors }, status: :unprocessable_entity  # 422
```

## Delegation to Services

For complex business logic:

```ruby
# Good - Delegate to service
class OrdersController < ApplicationController
  def create
    result = Orders::CreateService.new(order_params, current_user).call

    if result.success?
      render json: result.value, status: :created
    else
      render json: { errors: result.errors }, status: :unprocessable_entity
    end
  end
end

# Bad - Business logic in controller
class OrdersController < ApplicationController
  def create
    @order = Order.new(order_params)
    @order.user = current_user
    @order.total = calculate_total(@order)

    if current_user.premium?
      @order.discount = apply_discount(@order)
    end

    if @order.save
      send_confirmation_email(@order)
      track_analytics(@order)
      render json: @order, status: :created
    else
      render json: { errors: @order.errors }, status: :unprocessable_entity
    end
  end

  private

  def calculate_total(order)
    # 20 lines of calculation logic...
  end

  def apply_discount(order)
    # 15 lines of discount logic...
  end

  # etc...
end
```

## Pagination

Always paginate list endpoints:

```ruby
# Using Kaminari
def index
  @posts = Post.published
    .page(params[:page])
    .per(params[:per_page] || 25)

  render json: @posts, meta: pagination_meta(@posts)
end

private

def pagination_meta(collection)
  {
    current_page: collection.current_page,
    next_page: collection.next_page,
    prev_page: collection.prev_page,
    total_pages: collection.total_pages,
    total_count: collection.total_count
  }
end
```

## Testing Requirements

Every controller action MUST have request specs:

```ruby
RSpec.describe 'Api::Posts', type: :request do
  let(:user) { create(:user) }
  let(:headers) { { 'Authorization' => "Bearer #{user.auth_token}" } }

  describe 'GET /api/posts' do
    it 'returns posts' do
      create_list(:post, 3)
      get '/api/posts', headers: headers

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body).size).to eq(3)
    end
  end

  describe 'POST /api/posts' do
    context 'with valid params' do
      let(:valid_params) { { post: { title: 'Title', body: 'Body' } } }

      it 'creates a post' do
        expect {
          post '/api/posts', params: valid_params, headers: headers
        }.to change(Post, :count).by(1)

        expect(response).to have_http_status(:created)
      end
    end

    context 'with invalid params' do
      let(:invalid_params) { { post: { title: '' } } }

      it 'returns validation errors' do
        post '/api/posts', params: invalid_params, headers: headers

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)).to have_key('errors')
      end
    end

    context 'without authentication' do
      it 'returns unauthorized' do
        post '/api/posts', params: { post: { title: 'Title' } }

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'DELETE /api/posts/:id' do
    let(:post) { create(:post, user: user) }

    it 'deletes the post' do
      expect {
        delete "/api/posts/#{post.id}", headers: headers
      }.to change(Post, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end

    context 'when not authorized' do
      let(:other_post) { create(:post) }

      it 'returns forbidden' do
        delete "/api/posts/#{other_post.id}", headers: headers

        expect(response).to have_http_status(:forbidden)
      end
    end
  end
end
```

## Anti-Patterns to Avoid

❌ Fat controllers with business logic
❌ Direct model manipulation without service layer
❌ No error handling
❌ Inconsistent response formats
❌ No authorization checks
❌ Mixing HTML and API responses in same controller
❌ Instance variables in API controllers (use local variables)

## Best Practices

✅ Keep actions under 15 lines
✅ Delegate to services for complex logic
✅ Use consistent error responses
✅ Always authorize sensitive actions
✅ Use strong parameters
✅ Return appropriate HTTP status codes
✅ Paginate list endpoints
✅ Comprehensive request specs
