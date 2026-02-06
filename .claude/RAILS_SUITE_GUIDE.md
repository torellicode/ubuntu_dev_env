# Claude Code Enterprise Rails Development Suite

**Version**: 1.0
**Created**: 2026-02-06

## Overview

This repository contains a complete enterprise-level configuration for Claude Code optimized for Ruby on Rails development. It transforms Claude into a senior Rails developer with specialized knowledge, custom skills, and automated workflows.

## What's Included

### 1. **CLAUDE.md** - Enterprise Rails Knowledge Base
Comprehensive Rails patterns and best practices:
- Service Objects, Query Objects, Form Objects, Presenters
- ActiveRecord optimization and N+1 prevention
- Security standards (SQL injection, XSS, CSRF protection)
- Testing patterns with RSpec
- Performance optimization strategies
- Code quality standards (RuboCop, Brakeman)

### 2. **Custom Skills** - Rails-Specific Commands
Located in `.claude/skills/`:

- **rails-commit**: Create semantic commits following Rails conventions
- **rails-test**: Run test suite with intelligent failure analysis
- **rails-migration**: Generate production-ready migrations with proper indexing
- **rails-generate**: Generate Rails components with enterprise patterns
- **rails-security**: Run security audits (Brakeman, bundle-audit)

### 3. **Specialized Subagents** - Expert AI Workers
Located in `.claude/agents/`:

- **rails-reviewer**: Expert code reviewer for security, performance, and best practices
- **rails-debugger**: Debugging specialist for complex Rails issues
- **rails-refactor**: Refactoring expert applying enterprise patterns

### 4. **Modular Rules** - Context-Aware Guidelines
Located in `.claude/rules/`:

- **models.md**: ActiveRecord patterns, validations, associations, query optimization
- **controllers.md**: RESTful conventions, authorization, error handling
- **security.md**: Security requirements and vulnerability prevention

### 5. **MCP Configuration** - External Service Integration
`.mcp.json` template for:
- GitHub integration (PR reviews, issues)
- PostgreSQL database introspection
- Redis cache management
- Sentry error tracking

### 6. **Permissions & Settings** - Safe Development
`.claude/settings.json` configures:
- Allowed/denied operations
- Security restrictions (credentials, secrets)
- Command aliases
- Automated hooks

### 7. **Memory Patterns** - Reusable Code Templates
`.claude/memory/patterns.md` contains quick-reference patterns for:
- Service Objects, Query Objects, Form Objects
- Background Jobs, API Serializers
- Testing patterns, Factories
- Performance optimizations

## Getting Started

### Initial Setup

1. **This configuration is already installed** in this repository
2. **Review CLAUDE.md** to understand the patterns Claude will follow
3. **Test a skill**: Try `/rails-commit` (use the Skill tool)
4. **Configure MCP** (optional): Edit `.mcp.json` and enable desired services

### Using Custom Skills

Skills are invoked using the Skill tool (slash commands):

```
/rails-commit       # Create a semantic commit
/rails-test         # Run tests with analysis
/rails-migration    # Generate migrations
/rails-generate     # Generate Rails components
/rails-security     # Run security audit
```

**Example**:
```
User: "I've staged my changes, create a commit"
Claude: [Uses rails-commit skill]
```

### Using Specialized Subagents

Subagents are invoked through natural conversation or explicit Task delegation:

**Code Review**:
```
User: "Review the User model for issues"
Claude: [Uses rails-reviewer agent]
```

**Debugging**:
```
User: "Debug why tests are failing in PostsController"
Claude: [Uses rails-debugger agent]
```

**Refactoring**:
```
User: "Extract the order creation logic to a service object"
Claude: [Uses rails-refactor agent]
```

### Project-Specific Configuration

For each new Rails project:

1. **Copy configuration files**:
   ```bash
   cp CLAUDE.md your-project/CLAUDE.md
   cp -r .claude your-project/.claude
   cp .mcp.json your-project/.mcp.json
   ```

2. **Customize CLAUDE.md** with project-specific info:
   - Team conventions
   - Domain models
   - Architecture decisions
   - Deployment process

3. **Update .claude/rules/** for project-specific patterns

4. **Enable MCP servers** as needed for your workflow

## Configuration Files Reference

### CLAUDE.md
**Location**: Project root
**Purpose**: Main knowledge base for Rails development
**Scope**: Project-specific patterns and conventions
**When to edit**: Adding project conventions, domain patterns

### .claude/skills/
**Location**: `.claude/skills/[skill-name]/SKILL.md`
**Purpose**: Reusable command-like workflows
**Scope**: Repeatable tasks (commit, test, generate)
**When to edit**: Creating new workflows, modifying existing ones

### .claude/agents/
**Location**: `.claude/agents/[agent-name]/AGENT.md`
**Purpose**: Specialized AI agents for specific domains
**Scope**: Complex tasks (code review, debugging, refactoring)
**When to edit**: Adding new agent types, refining expertise

### .claude/rules/
**Location**: `.claude/rules/[domain].md`
**Purpose**: Context-aware guidelines by file path
**Scope**: Applied automatically based on file being edited
**When to edit**: Adding domain-specific conventions

### .mcp.json
**Location**: Project root
**Purpose**: External service integrations
**Scope**: Database, GitHub, monitoring tools
**When to edit**: Enabling/configuring external services

### .claude/settings.json
**Location**: `.claude/settings.json`
**Purpose**: Permissions, hooks, aliases
**Scope**: Safety rules and automation
**When to edit**: Adjusting permissions, adding hooks

## Common Workflows

### Workflow 1: Building a New Feature

```
1. User: "Add email verification to User model"
2. Claude uses rails-migration skill to generate migration
3. Claude updates User model following models.md rules
4. Claude generates tests following testing patterns
5. Claude uses rails-test skill to run tests
6. User: "Commit these changes"
7. Claude uses rails-commit skill to create semantic commit
```

### Workflow 2: Code Review

```
1. User: "Review the changes in app/controllers/posts_controller.rb"
2. Claude uses rails-reviewer agent to analyze code
3. Agent checks for:
   - Security vulnerabilities
   - N+1 queries
   - Authorization issues
   - Best practices violations
4. Claude provides detailed feedback with fixes
```

### Workflow 3: Debugging Production Issue

```
1. User: "Users are getting 500 errors on /api/posts"
2. Claude uses rails-debugger agent to investigate
3. Agent checks logs, database queries, code paths
4. Identifies root cause (e.g., missing association preload)
5. Provides fix and prevention strategy
```

### Workflow 4: Security Audit

```
1. User: "/rails-security"
2. Claude runs Brakeman and bundle-audit
3. Analyzes results and categorizes by severity
4. Provides remediation steps for each issue
5. Suggests security improvements
```

### Workflow 5: Refactoring

```
1. User: "This OrdersController#create method is too long, refactor it"
2. Claude uses rails-refactor agent
3. Agent extracts Service Object following patterns.md
4. Maintains all tests (green-refactor-green)
5. Creates comprehensive tests for new service
```

## Customization Guide

### Adding a New Skill

1. Create directory: `.claude/skills/my-skill/`
2. Create `SKILL.md` with frontmatter:
   ```yaml
   ---
   name: my-skill
   description: Brief description
   allowed-tools:
     - Bash(*)
     - Read
     - Edit
   ---

   # Skill implementation here
   ```
3. Test with `/my-skill`

### Adding a New Subagent

1. Create directory: `.claude/agents/my-agent/`
2. Create `AGENT.md` with agent instructions
3. Invoke naturally: "Use my-agent to analyze X"

### Adding Project-Specific Rules

1. Create `.claude/rules/my-domain.md`
2. Add frontmatter with path patterns:
   ```yaml
   ---
   paths:
     - "app/services/**/*.rb"
   ---

   # Rules for service objects
   ```

### Configuring MCP Server

1. Edit `.mcp.json`
2. Set required environment variables
3. Change `"enabled": true`
4. Restart Claude Code

## Best Practices

### DO:
✅ Keep CLAUDE.md updated with project conventions
✅ Use skills for repetitive tasks
✅ Let agents handle complex analysis
✅ Review and approve risky operations
✅ Update patterns.md with new discoveries
✅ Run security audits regularly
✅ Keep dependencies updated

### DON'T:
❌ Commit secrets to .mcp.json (use environment variables)
❌ Disable security rules without good reason
❌ Skip tests when refactoring
❌ Ignore Brakeman/bundle-audit warnings
❌ Over-configure - start simple, add as needed

## Troubleshooting

### Skills not working
- Verify SKILL.md frontmatter is valid YAML
- Check file is in `.claude/skills/[name]/SKILL.md`
- Try restarting Claude Code

### Agents not being used
- Be explicit: "Use rails-reviewer to analyze this"
- Check AGENT.md exists in `.claude/agents/[name]/`

### MCP servers not connecting
- Verify environment variables are set
- Check `"enabled": true` in .mcp.json
- Review setup_instructions for that server
- Restart Claude Code

### Rules not applying
- Check path patterns in frontmatter
- Ensure file being edited matches pattern
- Verify YAML frontmatter is valid

## Maintenance

### Weekly
- Run `/rails-security` to check for vulnerabilities
- Update dependencies: `bundle update`
- Review and update CLAUDE.md with new patterns

### Monthly
- Review and clean up unused skills/agents
- Update .claude/rules/ with new conventions
- Audit .claude/settings.json permissions

### Per Project
- Customize CLAUDE.md for project specifics
- Add domain models and architecture notes
- Document team conventions and workflows

## File Structure

```
.
├── CLAUDE.md                    # Main Rails knowledge base
├── RAILS_SUITE_GUIDE.md         # This file
├── .mcp.json                    # MCP server configuration
├── .claude/
│   ├── settings.json            # Permissions and hooks
│   ├── skills/                  # Custom skills
│   │   ├── rails-commit/
│   │   │   └── SKILL.md
│   │   ├── rails-test/
│   │   │   └── SKILL.md
│   │   ├── rails-migration/
│   │   │   └── SKILL.md
│   │   ├── rails-generate/
│   │   │   └── SKILL.md
│   │   └── rails-security/
│   │       └── SKILL.md
│   ├── agents/                  # Specialized subagents
│   │   ├── rails-reviewer/
│   │   │   └── AGENT.md
│   │   ├── rails-debugger/
│   │   │   └── AGENT.md
│   │   └── rails-refactor/
│   │       └── AGENT.md
│   ├── rules/                   # Context-aware guidelines
│   │   ├── models.md
│   │   ├── controllers.md
│   │   └── security.md
│   └── memory/                  # Pattern library
│       └── patterns.md
└── [Your Rails project files]
```

## Examples

### Example 1: Creating a New Feature

**Task**: Add post publishing functionality

```
User: "Add a published boolean to posts and a publish action in the controller"

Claude: I'll create this feature following Rails best practices.

[Uses rails-migration skill]
Generated migration: db/migrate/20260206_add_published_to_posts.rb

[Updates model following models.md rules]
Added validation and scope to Post model

[Updates controller following controllers.md rules]
Added publish action with authorization

[Generates tests]
Created RSpec tests for model and controller

[Uses rails-test skill]
All tests passing ✓

User: "Commit these changes"

[Uses rails-commit skill]
Created commit: feat(posts): add publishing functionality
```

### Example 2: Security Audit

```
User: "/rails-security"

Claude: Running comprehensive security audit...

[Executes Brakeman and bundle-audit]

Found 2 issues:

CRITICAL: SQL Injection in UsersController#search
File: app/controllers/users_controller.rb:23
Fix: Use parameterized query instead of string interpolation

HIGH: CVE-2023-12345 in rack gem
Fix: bundle update rack

Recommendations:
1. Fix SQL injection immediately
2. Update rack gem before deployment
3. Add rate limiting to search endpoint
```

### Example 3: Code Review

```
User: "Review app/services/orders/create_service.rb"

Claude: [Uses rails-reviewer agent]

Code Review Summary:
Files Reviewed: 1
Issues Found: 3

HIGH: Missing transaction wrapper
Lines 12-25 modify multiple models but aren't in a transaction.
Fix: Wrap in ApplicationRecord.transaction do...end

MEDIUM: No error handling
Service doesn't handle ActiveRecord::RecordInvalid
Fix: Add rescue block and return Result.failure(errors)

LOW: Missing tests
No RSpec tests found for this service
Fix: Create spec/services/orders/create_service_spec.rb

Overall: Good structure, needs error handling and tests.
```

## Updates and Versioning

- **Version 1.0**: Initial enterprise Rails suite
- Check GitHub for updates and community contributions
- Submit improvements via pull requests

## Resources

- [Rails Guides](https://guides.rubyonrails.org/)
- [RuboCop Rails](https://github.com/rubocop/rubocop-rails)
- [Brakeman Security Scanner](https://brakemanscanner.org/)
- [RSpec Documentation](https://rspec.info/)
- [Pundit Authorization](https://github.com/varvet/pundit)

## Support

For issues or questions:
1. Check this guide first
2. Review relevant .md files in .claude/
3. Check Claude Code documentation
4. Open an issue on GitHub

---

**Remember**: This suite is a starting point. Customize it to match your team's conventions and project needs. Keep it updated as you discover new patterns and best practices.

Happy Rails development with Claude! 🚀
