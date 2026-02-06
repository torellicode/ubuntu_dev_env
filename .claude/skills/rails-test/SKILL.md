---
name: rails-test
description: Run Rails test suite and analyze failures
allowed-tools:
  - Bash(bundle exec *)
  - Read
  - Grep
  - Glob
---

# Rails Test Runner

Run Rails tests intelligently and analyze failures with actionable insights.

## Test Commands

### RSpec (Primary)
```bash
# Full suite
bundle exec rspec

# Specific file
bundle exec rspec spec/models/user_spec.rb

# Specific line
bundle exec rspec spec/models/user_spec.rb:42

# By type
bundle exec rspec spec/models
bundle exec rspec spec/controllers
bundle exec rspec spec/requests
bundle exec rspec spec/system

# Failed tests only
bundle exec rspec --only-failures

# With coverage
COVERAGE=true bundle exec rspec
```

### Minitest (Alternative)
```bash
# Full suite
bundle exec rails test

# By type
bundle exec rails test:models
bundle exec rails test:controllers
bundle exec rails test:integration
bundle exec rails test:system

# Specific file
bundle exec rails test test/models/user_test.rb
```

## Execution Steps

1. **Determine Test Framework**
   - Check `Gemfile` for `rspec-rails` or use Minitest
   - Read `spec/spec_helper.rb` or `test/test_helper.rb`

2. **Run Appropriate Tests**
   - If user specified file/type: run that specific test
   - Otherwise: run full suite
   - Capture output with error details

3. **Analyze Failures**
   For each failure, identify:
   - **Type**: Syntax error, failing assertion, exception, timeout
   - **Location**: File and line number
   - **Root cause**: What's actually wrong
   - **Pattern**: Is this a common Rails issue?

4. **Provide Solutions**
   Common patterns:
   - **N+1 queries**: Add `includes()` or `preload()`
   - **Factory issues**: Check FactoryBot definition
   - **DB state**: May need `DatabaseCleaner` configuration
   - **Missing dependencies**: Check `rails_helper.rb` requires
   - **Flaky tests**: Look for time-dependent code, random data
   - **Routing errors**: Check `config/routes.rb`
   - **Authentication**: Add `before_action` or login helper

5. **Test Coverage Analysis**
   If SimpleCov is enabled:
   - Read `coverage/index.html` or `.resultset.json`
   - Identify uncovered lines
   - Suggest tests for missing coverage

## Common Issues & Solutions

### Issue: `ActiveRecord::RecordNotFound`
**Cause**: Factory or fixture doesn't create required associations
**Solution**: Check factory definition, add `create(:associated_model)`

### Issue: `NoMethodError: undefined method`
**Cause**: Missing association, helper, or method
**Solution**:
- Check model associations
- Verify helper is included in spec
- Ensure method exists in class

### Issue: `Expected: 200, Got: 401`
**Cause**: Authentication not set up in test
**Solution**: Add authentication helper:
```ruby
# spec/support/auth_helper.rb
def sign_in(user)
  post '/login', params: { email: user.email, password: user.password }
end
```

### Issue: Database state contamination
**Cause**: Tests not cleaning up properly
**Solution**: Configure DatabaseCleaner:
```ruby
# spec/rails_helper.rb
RSpec.configure do |config|
  config.use_transactional_fixtures = true
  # or
  config.before(:suite) do
    DatabaseCleaner.strategy = :transaction
    DatabaseCleaner.clean_with(:truncation)
  end
end
```

### Issue: Slow test suite
**Cause**: Too many database hits, external API calls
**Solution**:
- Use `build_stubbed` instead of `create` where possible
- Mock external services with VCR or WebMock
- Use `let` instead of `before` for lazy loading
- Consider parallel testing: `parallel_tests` gem

## Output Format

After running tests, provide:

1. **Summary**: X examples, Y failures, Z pending
2. **Coverage**: Current percentage (if available)
3. **Failures**: For each failure:
   - File and line number as clickable link
   - Error message
   - Root cause analysis
   - Suggested fix with code example
4. **Performance**: Test run time, slow specs

## Example

```
Running: bundle exec rspec spec/models

Summary: 47 examples, 2 failures, 0 pending
Coverage: 84.3% (target: 80%)
Run time: 12.4 seconds

Failures:

1. [spec/models/user_spec.rb:23](spec/models/user_spec.rb#L23)

   Error:
     ActiveRecord::RecordNotFound: Couldn't find Company with id=1

   Root Cause:
     User factory creates a user with company_id=1, but no company exists

   Solution:
     Update factory to create associated company:

     ```ruby
     FactoryBot.define do
       factory :user do
         email { Faker::Internet.email }
         company # Creates associated company
       end
     end
     ```

2. [spec/requests/posts_spec.rb:42](spec/requests/posts_spec.rb#L42)

   Error:
     Expected response to be 200, got 401

   Root Cause:
     Request requires authentication but test doesn't sign in

   Solution:
     Add authentication before the request:

     ```ruby
     let(:user) { create(:user) }
     before { sign_in(user) }

     it 'returns posts' do
       get '/posts'
       expect(response).to have_http_status(:ok)
     end
     ```
```

## Advanced Options

- **Run with profiling**: `bundle exec rspec --profile 10` (show 10 slowest tests)
- **Bisect failures**: `bundle exec rspec --bisect` (find minimal reproduction)
- **Format options**: `--format documentation` or `--format json`
- **Seed control**: `--seed 12345` (reproducible random order)
