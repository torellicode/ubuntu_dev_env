# Quick Start - Enterprise Rails Suite for Claude Code

## What You Just Got

Your Claude Code is now configured as an **enterprise-level senior Rails developer** with:

✅ **5 Custom Skills** - Rails-specific commands
✅ **3 Specialized Agents** - Expert AI workers
✅ **3 Rule Sets** - Context-aware guidelines
✅ **MCP Templates** - Database/service integration
✅ **Pattern Library** - Reusable code templates
✅ **Security Configuration** - Safe development settings

## Try It Right Now

### 1. Test a Skill (Custom Command)

**Available skills**:
- `/rails-commit` - Create semantic commits
- `/rails-test` - Run tests with analysis
- `/rails-migration` - Generate migrations
- `/rails-generate` - Generate Rails components
- `/rails-security` - Security audit

**Try this**:
```
You: "What skills do I have?"
```

### 2. Use an Agent (Specialized AI)

**Available agents**:
- `rails-reviewer` - Code review expert
- `rails-debugger` - Debugging specialist
- `rails-refactor` - Refactoring expert

**Try this**:
```
You: "Review the security of this code: User.where(\"email = '#{params[:email]}'\")"
```
Claude will use the rails-reviewer agent to analyze it!

### 3. See the Knowledge Base

**Try this**:
```
You: "What Rails patterns should I follow for service objects?"
```
Claude will reference CLAUDE.md automatically!

## File Guide (What Does What)

| File | Purpose | When You Need It |
|------|---------|------------------|
| [CLAUDE.md](CLAUDE.md) | Rails patterns & conventions | **Read first!** Core knowledge |
| [RAILS_SUITE_GUIDE.md](RAILS_SUITE_GUIDE.md) | Complete documentation | Detailed setup and usage |
| [QUICKSTART.md](QUICKSTART.md) | This file | Getting started |
| `.claude/skills/` | Custom commands | Creating workflows |
| `.claude/agents/` | Specialized AI workers | Complex tasks |
| `.claude/rules/` | Auto-applied guidelines | File-specific rules |
| `.claude/memory/patterns.md` | Code templates | Quick reference |
| `.claude/settings.json` | Permissions & hooks | Safety configuration |
| `.mcp.json` | External services | Database/API integration |

## What Happens Automatically

When you're working on Rails code, Claude will:

1. **Follow enterprise patterns** from CLAUDE.md
2. **Apply context rules** based on the file you're editing:
   - Editing `app/models/*.rb` → applies models.md rules
   - Editing `app/controllers/*.rb` → applies controllers.md rules
   - Any file → applies security.md rules

3. **Use specialized knowledge**:
   - Service Objects, Query Objects, Form Objects
   - N+1 query prevention
   - Security best practices
   - Testing patterns

## Example Conversation

```
You: "I need to add email verification to my User model"

Claude: I'll create this feature following Rails enterprise patterns.

Let me:
1. Generate a migration for email_verified field
2. Update the User model with proper validations
3. Create RSpec tests
4. Generate a verification mailer

[Creates migration]
[Updates model following .claude/rules/models.md]
[Generates tests]
[Creates mailer]

All files created with enterprise patterns applied!

You: "Commit these changes"

Claude: [Uses /rails-commit skill automatically]
Created semantic commit:
feat(auth): implement email verification

- Add email_verified boolean to users
- Generate verification tokens
- Create verification mailer
- Add comprehensive RSpec tests

Co-Authored-By: Claude Sonnet 4.5 <noreply@anthropic.com>
```

## Next Steps

### For This Dev Environment Project
This is your dev environment setup, not a Rails app yet. When you create Rails projects:

1. **Copy the configuration**:
   ```bash
   cp -r .claude your-rails-project/
   cp CLAUDE.md your-rails-project/
   cp .mcp.json your-rails-project/
   ```

2. **Customize CLAUDE.md** for each project with:
   - Project-specific models and architecture
   - Team conventions
   - Deployment process

### Enable MCP Servers (Optional)

Edit `.mcp.json` to enable:
- **GitHub** - PR reviews, issue management
- **PostgreSQL** - Database introspection
- **Redis** - Cache management
- **Sentry** - Error tracking

Set environment variables and change `"enabled": false` to `"enabled": true`

### Learn More

- **Full Documentation**: [RAILS_SUITE_GUIDE.md](RAILS_SUITE_GUIDE.md)
- **Rails Patterns**: [CLAUDE.md](CLAUDE.md)
- **Code Templates**: [.claude/memory/patterns.md](.claude/memory/patterns.md)

## Testing the Suite

Try these commands to see your new capabilities:

1. **Ask about patterns**:
   ```
   "What's the proper structure for a Rails model?"
   "How should I handle complex business logic in Rails?"
   "Show me the pattern for service objects"
   ```

2. **Request code review**:
   ```
   "Review this controller for issues: [paste code]"
   "Check this model for N+1 queries"
   ```

3. **Get debugging help**:
   ```
   "Debug this error: ActiveRecord::RecordNotFound"
   "Why is this test failing?"
   ```

4. **Ask for refactoring**:
   ```
   "Extract this controller logic to a service object"
   "Refactor this query into a Query Object"
   ```

## Key Features You Now Have

### 1. Automatic Best Practices
Claude will automatically:
- Use UUID primary keys
- Add proper indexes
- Prevent N+1 queries
- Follow security guidelines
- Structure code correctly

### 2. Smart Code Generation
When generating code, Claude will:
- Follow enterprise patterns
- Add comprehensive tests
- Include proper error handling
- Apply security measures

### 3. Context-Aware Assistance
Claude knows:
- When to use Service Objects
- When to extract Query Objects
- How to structure models properly
- Security vulnerabilities to avoid

### 4. Quality Enforcement
Every response will consider:
- RuboCop style guide
- Brakeman security scan
- Test coverage requirements
- Performance implications

## Customization

### Add Your Own Patterns

Edit `.claude/memory/patterns.md` with patterns you discover:
```markdown
## Custom Pattern Name

**Purpose**: What it does

**Structure**:
```ruby
# Your code template
```

**Usage**: How to use it
```

### Add Project Rules

Create `.claude/rules/your-domain.md`:
```yaml
---
paths:
  - "app/your-domain/**/*.rb"
---

# Your specific rules
```

### Create Custom Skills

1. Make directory: `.claude/skills/my-skill/`
2. Create `SKILL.md` with your workflow
3. Use with `/my-skill`

## Support

- **Questions?** Check [RAILS_SUITE_GUIDE.md](RAILS_SUITE_GUIDE.md)
- **Issues?** Review the Troubleshooting section in the guide
- **Want more?** Customize `.claude/` files for your needs

---

**You're all set!** Start a conversation and see Claude's new Rails expertise in action! 🚀

**Pro Tip**: Just talk naturally - Claude will use the right skills, agents, and patterns automatically based on what you're asking for.
