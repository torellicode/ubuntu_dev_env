---
paths:
  - "**/*.rb"
  - "**/*.erb"
  - "config/**/*"
---

# Security Rules

## Critical Security Requirements

### 1. SQL Injection Prevention

**NEVER** interpolate user input into SQL:

```ruby
# ❌ DANGEROUS - SQL Injection
User.where("email = '#{params[:email]}'")
User.where("name LIKE '%#{params[:search]}%'")

# ✅ SAFE - Parameterized queries
User.where("email = ?", params[:email])
User.where("name LIKE ?", "%#{params[:search]}%")
User.where(email: params[:email])  # Hash syntax

# For LIKE with user input, sanitize:
User.where("name LIKE ?", "%#{sanitize_sql_like(params[:search])}%")
```

### 2. Cross-Site Scripting (XSS) Prevention

**NEVER** use `html_safe` or `raw` with user input:

```ruby
# ❌ DANGEROUS - XSS
<%= raw @user.bio %>
<%= @post.body.html_safe %>

# ✅ SAFE - Auto-escaped
<%= @user.bio %>

# If HTML needed, sanitize:
<%= sanitize @user.bio, tags: %w[p br strong em], attributes: %w[href] %>
```

### 3. Mass Assignment Protection

**ALWAYS** use strong parameters:

```ruby
# ❌ DANGEROUS
User.create(params[:user])
@user.update_attributes(params[:user])

# ✅ SAFE
User.create(user_params)
@user.update(user_params)

private

def user_params
  params.require(:user).permit(:email, :name)
end
```

### 4. Command Injection Prevention

**NEVER** pass user input to system commands:

```ruby
# ❌ DANGEROUS
system("ls #{params[:dir]}")
`git log #{params[:branch]}`
exec("rm -rf #{params[:path]}")

# ✅ SAFE - Use array syntax
system("ls", params[:dir])

# Better - Use Ruby alternatives
Dir.entries(params[:dir])
```

### 5. Authentication

Use `has_secure_password` or Devise:

```ruby
# Good - has_secure_password
class User < ApplicationRecord
  has_secure_password
end

# In controller
user = User.find_by(email: params[:email])
if user&.authenticate(params[:password])
  # Login successful
end

# ❌ Never store passwords in plain text
# ❌ Never log passwords
# ❌ Never return passwords in API responses
```

### 6. Authorization

Implement authorization on ALL sensitive actions:

```ruby
# Using Pundit
class PostsController < ApplicationController
  def update
    @post = Post.find(params[:id])
    authorize @post  # Checks PostPolicy#update?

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

  def destroy?
    @user == @post.author || @user.admin?
  end
end
```

### 7. CSRF Protection

**ALWAYS** enabled (default in Rails):

```ruby
# app/controllers/application_controller.rb
class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception
end

# For API-only apps
class ApplicationController < ActionController::API
  # CSRF not needed for stateless API with token auth
end
```

### 8. Secrets Management

**NEVER** commit secrets to git:

```ruby
# ❌ DANGEROUS
API_KEY = "sk_live_abc123"
database_password = "mypassword123"

# ✅ SAFE - Use Rails credentials
# Run: rails credentials:edit
# Access: Rails.application.credentials.api_key

# Or environment variables
API_KEY = ENV['API_KEY']

# .gitignore must include:
# .env
# config/credentials/*.key
# config/master.key
```

### 9. Secure Headers

Configure security headers:

```ruby
# config/application.rb
config.force_ssl = true  # Production only

# Use secure_headers gem
# Gemfile
gem 'secure_headers'

# config/initializers/secure_headers.rb
SecureHeaders::Configuration.default do |config|
  config.x_frame_options = "DENY"
  config.x_content_type_options = "nosniff"
  config.x_xss_protection = "1; mode=block"
  config.x_download_options = "noopen"
  config.referrer_policy = "strict-origin-when-cross-origin"

  config.csp = {
    default_src: %w['self' https:],
    script_src: %w['self'],
    style_src: %w['self' 'unsafe-inline'],
    img_src: %w['self' https: data:],
    connect_src: %w['self'],
    font_src: %w['self'],
    object_src: %w['none'],
    frame_ancestors: %w['none']
  }
end
```

### 10. Session Security

Configure secure session cookies:

```ruby
# config/initializers/session_store.rb
Rails.application.config.session_store :cookie_store,
  key: '_app_session',
  secure: Rails.env.production?,  # HTTPS only in production
  httponly: true,  # Not accessible via JavaScript
  same_site: :lax  # CSRF protection
```

### 11. Rate Limiting

Implement rate limiting on sensitive endpoints:

```ruby
# Use rack-attack gem
# Gemfile
gem 'rack-attack'

# config/initializers/rack_attack.rb
Rack::Attack.throttle('login attempts', limit: 5, period: 60) do |req|
  if req.path == '/login' && req.post?
    req.ip
  end
end

Rack::Attack.throttle('api requests', limit: 100, period: 60) do |req|
  req.ip if req.path.start_with?('/api/')
end
```

### 12. File Upload Security

Validate and scan uploaded files:

```ruby
class Avatar < ApplicationRecord
  has_one_attached :image

  validates :image, content_type: ['image/png', 'image/jpg', 'image/jpeg'],
                    size: { less_than: 5.megabytes }
end

# Scan for malware (use ClamAV or similar)
class UploadController < ApplicationController
  def create
    file = params[:file]

    # Validate file type
    return render json: { error: 'Invalid file type' }, status: :bad_request unless valid_file_type?(file)

    # Scan for viruses
    return render json: { error: 'File failed security scan' }, status: :bad_request unless virus_free?(file)

    # Process file
  end
end
```

### 13. Sensitive Data in Logs

Filter sensitive data from logs:

```ruby
# config/initializers/filter_parameter_logging.rb
Rails.application.config.filter_parameters += [
  :password,
  :password_confirmation,
  :secret,
  :token,
  :api_key,
  :ssn,
  :credit_card,
  :cvv,
  :pin
]

# Never log sensitive data
# ❌ DANGEROUS
logger.info "User #{user.email} logged in with password #{params[:password]}"

# ✅ SAFE
logger.info "User #{user.email} logged in successfully"
```

### 14. Dependency Security

Keep dependencies updated and scan for vulnerabilities:

```bash
# Add to Gemfile
group :development do
  gem 'brakeman', require: false
  gem 'bundler-audit', require: false
end

# Run regularly
bundle exec brakeman --no-pager
bundle exec bundle-audit check --update

# In CI/CD
# .github/workflows/security.yml
- name: Security Audit
  run: |
    bundle exec brakeman --exit-on-warn
    bundle exec bundle-audit check --update
```

### 15. Insecure Direct Object References

Scope queries to current user:

```ruby
# ❌ DANGEROUS - Any user can access any post
def show
  @post = Post.find(params[:id])
end

# ✅ SAFE - Only user's posts
def show
  @post = current_user.posts.find(params[:id])
end

# ✅ SAFE - With authorization
def show
  @post = Post.find(params[:id])
  authorize @post  # Pundit checks if user can view
end
```

### 16. Open Redirects

Validate redirect URLs:

```ruby
# ❌ DANGEROUS - Open redirect
def logout
  redirect_to params[:return_to]
end

# ✅ SAFE - Whitelist allowed URLs
def logout
  allowed_urls = [root_path, dashboard_path]
  redirect_url = allowed_urls.include?(params[:return_to]) ? params[:return_to] : root_path
  redirect_to redirect_url
end

# Or check for relative URLs only
def logout
  if params[:return_to]&.starts_with?('/')
    redirect_to params[:return_to]
  else
    redirect_to root_path
  end
end
```

### 17. Timing Attacks

Use constant-time comparison for secrets:

```ruby
# ❌ DANGEROUS - Timing attack vulnerable
def valid_token?(provided_token)
  stored_token == provided_token
end

# ✅ SAFE - Constant-time comparison
def valid_token?(provided_token)
  ActiveSupport::SecurityUtils.secure_compare(stored_token, provided_token)
end
```

## Security Checklist

Before deploying, verify:

- [ ] No SQL injection vulnerabilities
- [ ] No XSS vulnerabilities
- [ ] Strong parameters on all controllers
- [ ] Authentication on sensitive endpoints
- [ ] Authorization on all actions
- [ ] CSRF protection enabled
- [ ] Secrets in Rails credentials, not code
- [ ] HTTPS enforced in production
- [ ] Secure session cookies configured
- [ ] Rate limiting implemented
- [ ] File uploads validated and scanned
- [ ] Sensitive data filtered from logs
- [ ] Dependencies scanned (brakeman, bundle-audit)
- [ ] No insecure direct object references
- [ ] No open redirects
- [ ] Constant-time comparison for secrets
- [ ] Security headers configured
- [ ] Regular security audits scheduled

## Security Tools

```bash
# Install security gems
bundle add brakeman bundler-audit --group development

# Run security scans
bundle exec brakeman --no-pager --confidence-level 2
bundle exec bundle-audit check --update

# In CI/CD
# Add to .github/workflows/test.yml
- name: Security Scan
  run: |
    bundle exec brakeman --exit-on-warn --no-pager
    bundle exec bundle-audit check --update
```

## References

- [Rails Security Guide](https://guides.rubyonrails.org/security.html)
- [OWASP Top 10](https://owasp.org/www-project-top-ten/)
- [Brakeman Scanner](https://brakemanscanner.org/)
- [Bundle Audit](https://github.com/rubysec/bundler-audit)
