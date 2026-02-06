---
name: rails-security
description: Run security audit and provide remediation steps
allowed-tools:
  - Bash(bundle exec brakeman *)
  - Bash(bundle exec bundle-audit *)
  - Bash(bundle *)
  - Read
  - Grep
  - Glob
---

# Rails Security Audit

Perform comprehensive security analysis using Brakeman and bundle-audit, then provide actionable remediation steps.

## Security Tools

### 1. Brakeman (Code Security Scanner)
Detects common security vulnerabilities in Rails code.

```bash
bundle exec brakeman --no-pager --confidence-level 2
```

**Checks for:**
- SQL injection
- Cross-Site Scripting (XSS)
- CSRF vulnerabilities
- Mass assignment
- Command injection
- Dangerous redirects
- Insecure defaults
- File access vulnerabilities

### 2. Bundle Audit (Dependency Scanner)
Checks for known vulnerabilities in gems.

```bash
bundle exec bundle-audit check --update
```

**Checks for:**
- CVEs in gem dependencies
- Outdated gems with security patches
- Advisory database updates

## Execution Steps

1. **Check if Tools are Installed**
   ```bash
   bundle list | grep -E "(brakeman|bundler-audit)"
   ```

   If not installed, recommend adding to Gemfile:
   ```ruby
   group :development do
     gem 'brakeman', require: false
     gem 'bundler-audit', require: false
   end
   ```

2. **Run Brakeman**
   Execute with appropriate confidence level:
   - High confidence (1): Critical issues only
   - Medium confidence (2): Recommended for CI
   - Low confidence (3): All potential issues

3. **Run Bundle Audit**
   Check for vulnerable dependencies

4. **Analyze Results**
   Categorize findings by severity:
   - **Critical**: Immediate action required
   - **High**: Fix before deployment
   - **Medium**: Schedule for next sprint
   - **Low**: Consider fixing

5. **Provide Remediation**
   For each issue:
   - Explain the vulnerability
   - Show vulnerable code
   - Provide secure alternative
   - Link to Rails security guides

## Common Vulnerabilities & Fixes

### 1. SQL Injection

**Vulnerable:**
```ruby
User.where("email = '#{params[:email]}'")
```

**Secure:**
```ruby
User.where("email = ?", params[:email])
# or
User.where(email: params[:email])
```

### 2. Cross-Site Scripting (XSS)

**Vulnerable:**
```ruby
<%= raw @user.bio %>
<%= @user.bio.html_safe %>
```

**Secure:**
```ruby
<%= @user.bio %>  # Automatically escaped
# or if HTML is needed:
<%= sanitize @user.bio, tags: %w[p br strong em] %>
```

### 3. Mass Assignment

**Vulnerable:**
```ruby
User.create(params[:user])  # No filtering
```

**Secure:**
```ruby
User.create(user_params)

private

def user_params
  params.require(:user).permit(:email, :name)
end
```

### 4. Command Injection

**Vulnerable:**
```ruby
system("ls #{params[:dir]}")
`git log #{params[:branch]}`
```

**Secure:**
```ruby
system("ls", params[:dir])
# or better: use Ruby libraries
Dir.entries(params[:dir])
```

### 5. Insecure Direct Object Reference

**Vulnerable:**
```ruby
@post = Post.find(params[:id])  # Any user can access any post
```

**Secure:**
```ruby
@post = current_user.posts.find(params[:id])  # Scoped to user
# or with authorization
@post = Post.find(params[:id])
authorize @post  # Pundit
```

### 6. Unsafe Redirect

**Vulnerable:**
```ruby
redirect_to params[:url]  # Open redirect vulnerability
```

**Secure:**
```ruby
allowed_urls = ['/dashboard', '/profile']
redirect_to allowed_urls.include?(params[:url]) ? params[:url] : '/dashboard'
# or
redirect_to root_path unless params[:url].starts_with?('/')
```

### 7. Weak Password Storage

**Vulnerable:**
```ruby
user.password = params[:password]  # Stored in plain text
```

**Secure:**
```ruby
class User < ApplicationRecord
  has_secure_password  # Uses bcrypt
end

# In controller:
user.update(password: params[:password])  # Automatically hashed
```

### 8. Missing CSRF Protection

**Vulnerable:**
```ruby
class ApplicationController < ActionController::Base
  skip_forgery_protection  # Never do this globally
end
```

**Secure:**
```ruby
class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception  # Default in Rails
end

# For API-only:
protect_from_forgery with: :null_session
```

### 9. Insecure Session Configuration

**Vulnerable:**
```ruby
# config/initializers/session_store.rb
Rails.application.config.session_store :cookie_store, key: '_app_session'
```

**Secure:**
```ruby
Rails.application.config.session_store :cookie_store,
  key: '_app_session',
  secure: Rails.env.production?,  # HTTPS only in production
  httponly: true,  # Not accessible via JavaScript
  same_site: :lax  # CSRF protection
```

### 10. Sensitive Data in Logs

**Vulnerable:**
```ruby
logger.info "User logged in: #{user.email}, password: #{params[:password]}"
```

**Secure:**
```ruby
# config/initializers/filter_parameter_logging.rb
Rails.application.config.filter_parameters += [
  :password, :password_confirmation, :ssn, :credit_card
]

# Logging
logger.info "User logged in: #{user.email}"  # Never log passwords
```

## Security Checklist

Run through this checklist:

- [ ] **Authentication**: Using devise or has_secure_password
- [ ] **Authorization**: Pundit/CanCanCan implemented
- [ ] **CSRF Protection**: Enabled (default)
- [ ] **SQL Injection**: Using parameterized queries
- [ ] **XSS Protection**: Not using `html_safe` or `raw` unsafely
- [ ] **Mass Assignment**: Strong parameters in all controllers
- [ ] **Secrets Management**: Using Rails credentials, not ENV vars in code
- [ ] **HTTPS**: Forced in production (`config.force_ssl = true`)
- [ ] **Secure Headers**: Content Security Policy configured
- [ ] **Rate Limiting**: Implemented for authentication, API endpoints
- [ ] **File Uploads**: Validated and scanned
- [ ] **Dependencies**: No known CVEs (bundle-audit clean)
- [ ] **Session Security**: Secure, httponly, samesite configured
- [ ] **Logging**: No sensitive data logged
- [ ] **Regular Updates**: Gems kept current

## Configuration Recommendations

### Content Security Policy
```ruby
# config/initializers/content_security_policy.rb
Rails.application.config.content_security_policy do |policy|
  policy.default_src :self, :https
  policy.font_src    :self, :https, :data
  policy.img_src     :self, :https, :data
  policy.object_src  :none
  policy.script_src  :self, :https
  policy.style_src   :self, :https
  policy.connect_src :self, :https
end
```

### Secure Headers Gem
```ruby
# Gemfile
gem 'secure_headers'

# config/initializers/secure_headers.rb
SecureHeaders::Configuration.default do |config|
  config.x_frame_options = "DENY"
  config.x_content_type_options = "nosniff"
  config.x_xss_protection = "1; mode=block"
  config.x_download_options = "noopen"
  config.x_permitted_cross_domain_policies = "none"
  config.referrer_policy = "strict-origin-when-cross-origin"
end
```

### Force SSL in Production
```ruby
# config/environments/production.rb
config.force_ssl = true
config.ssl_options = {
  hsts: { expires: 1.year, subdomains: true }
}
```

## Output Format

```
Security Audit Results
======================

Brakeman Scan:
--------------
Confidence Level: Medium
Scanned: 247 files
Duration: 12.3s

Issues Found: 3

[CRITICAL] SQL Injection - app/controllers/users_controller.rb:23
  Location: UsersController#search
  Code: User.where("email = '#{params[:email]}'")

  Impact: Attacker can execute arbitrary SQL queries

  Remediation:
    User.where("email = ?", params[:email])

  Reference: https://guides.rubyonrails.org/security.html#sql-injection

[HIGH] Cross-Site Scripting - app/views/posts/show.html.erb:12
  Location: posts/show template
  Code: <%= raw @post.body %>

  Impact: Stored XSS vulnerability

  Remediation:
    <%= sanitize @post.body, tags: %w[p br strong em], attributes: %w[href] %>

  Reference: https://guides.rubyonrails.org/security.html#cross-site-scripting-xss

[MEDIUM] Mass Assignment - app/controllers/posts_controller.rb:45
  Location: PostsController#create
  Code: Post.create(params[:post])

  Impact: Users can set unintended attributes

  Remediation:
    Post.create(post_params)

    private
    def post_params
      params.require(:post).permit(:title, :body)
    end

Bundle Audit:
-------------
Vulnerabilities Found: 1

[CVE-2023-12345] rack (2.2.6)
  Severity: High
  Advisory: Possible shell escape sequence injection vulnerability

  Solution: Update to rack >= 2.2.6.4
    bundle update rack

Summary:
--------
Critical: 1
High: 2
Medium: 1
Low: 0

Recommendation: Fix critical and high severity issues before deployment.
```

## CI/CD Integration

Add to your CI pipeline:

```yaml
# .github/workflows/security.yml
name: Security Audit
on: [push, pull_request]

jobs:
  security:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - name: Set up Ruby
        uses: ruby/setup-ruby@v1
        with:
          bundler-cache: true
      - name: Run Brakeman
        run: bundle exec brakeman --no-pager --confidence-level 2 --exit-on-warn
      - name: Run Bundle Audit
        run: |
          bundle exec bundle-audit check --update
```
