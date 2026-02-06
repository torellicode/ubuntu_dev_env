---
name: rails-commit
description: Create semantic commit following Rails conventions
allowed-tools:
  - Bash(git *)
  - Read
  - Grep
---

# Rails Semantic Commit

Create a professional semantic commit following Rails best practices.

## Steps

1. **Analyze Changes**
   Run these commands in parallel:
   - `git status` - See all files
   - `git diff --cached` - View staged changes
   - `git log --oneline -5` - Check recent commit style

2. **Determine Commit Type**
   - `feat(scope)`: New features, models, controllers, migrations
   - `fix(scope)`: Bug fixes in business logic
   - `refactor(scope)`: Code restructuring, service extraction
   - `perf(scope)`: Performance (caching, N+1 fixes, indexing)
   - `test(scope)`: Test additions or fixes
   - `docs(scope)`: README, comments, YARD docs
   - `chore(scope)`: Dependencies, config, CI/CD
   - `security(scope)`: Security patches, vulnerability fixes

3. **Choose Scope** (Rails-specific)
   - `models` - ActiveRecord models
   - `controllers` - Controller actions
   - `views` - Templates, partials
   - `services` - Service objects
   - `api` - API endpoints
   - `auth` - Authentication/authorization
   - `db` - Migrations, schema
   - `jobs` - Background jobs
   - `config` - Configuration files
   - `tests` - RSpec, fixtures

4. **Write Commit Message**
   Format: `type(scope): concise description`

   Good examples:
   - `feat(auth): add JWT refresh token rotation`
   - `fix(models): prevent N+1 query in User#active_posts`
   - `perf(cache): implement Redis caching for dashboard queries`
   - `refactor(services): extract user registration to service object`
   - `security(api): add rate limiting to public endpoints`

   **Body guidelines** (for significant changes):
   - Explain WHY, not WHAT (code shows what)
   - Reference issues: `Fixes #123` or `Closes #456`
   - Breaking changes: `BREAKING CHANGE: description`
   - Keep lines under 72 characters

5. **Stage and Commit**
   - If unstaged changes should be committed: `git add [files]`
   - Create commit with message
   - Run `git status` after to confirm
   - Add co-author: `Co-Authored-By: Claude Sonnet 4.5 <noreply@anthropic.com>`

## Important Rules

- **Never commit sensitive files**: `.env`, `credentials.yml.enc`, `master.key`
- **Use specific file staging**: Prefer `git add app/models/user.rb` over `git add .`
- **No --no-verify**: Don't skip hooks unless explicitly requested
- **Check test status**: Ensure tests pass before committing
- **Review before commit**: Show the diff and explain what's being committed

## Example Workflow

```bash
# See what's changed
git status
git diff --cached

# Stage specific files (not git add .)
git add app/models/user.rb spec/models/user_spec.rb

# Create semantic commit
git commit -m "$(cat <<'EOF'
feat(models): add email verification to User model

- Add email_verified boolean field
- Implement verification token generation
- Add email verification mailer
- Include RSpec tests for verification flow

Closes #234

Co-Authored-By: Claude Sonnet 4.5 <noreply@anthropic.com>
EOF
)"

# Verify
git status
git log -1 --stat
```
