# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Rails 8.0.1 application named "Dereg" using Ruby 3.3.6. It uses modern Rails defaults including:
- **Solid Queue** for background jobs (database-backed Active Job)
- **Solid Cache** for caching (database-backed Rails.cache)
- **Solid Cable** for WebSockets (database-backed Action Cable)
- **SQLite3** as the database
- **Tailwind CSS** for styling
- **Hotwire** (Turbo + Stimulus) for frontend interactivity
- **Importmap** for JavaScript module management
- **Propshaft** for asset pipeline

## Development Commands

### Setup
```bash
bin/setup                    # Initial setup: install dependencies and prepare database
```

### Running the Application
```bash
bin/dev                      # Start development server with Tailwind watcher (uses Procfile.dev)
bin/rails server             # Start Rails server only
bin/rails tailwindcss:watch  # Watch and rebuild Tailwind CSS
```

### Testing
```bash
bin/rails test               # Run all tests
bin/rails test test/models/example_test.rb        # Run specific test file
bin/rails test test/models/example_test.rb:10     # Run specific test at line 10
bin/rails test:system        # Run system tests (requires Chrome/Selenium)
```

### Code Quality
```bash
bin/rubocop                  # Run RuboCop linter (uses rubocop-rails-omakase config)
bin/rubocop -a              # Auto-correct RuboCop offenses
bin/brakeman                # Run security vulnerability scanner
```

### Database
```bash
bin/rails db:create          # Create databases
bin/rails db:migrate         # Run pending migrations
bin/rails db:seed            # Load seed data
bin/rails db:reset           # Drop, create, migrate, and seed database
```

Note: This application uses three separate SQLite databases:
- Main database (application data)
- `db/cable_schema.rb` - Solid Cable (WebSocket connections)
- `db/cache_schema.rb` - Solid Cache (caching)
- `db/queue_schema.rb` - Solid Queue (background jobs)

### Background Jobs
```bash
bin/jobs                     # Start Solid Queue worker for background jobs
```

### Asset Management
```bash
bin/rails assets:precompile  # Precompile assets for production
bin/importmap               # Manage JavaScript dependencies via importmap
```

## Deployment

This application is configured for deployment with **Kamal** (containerized deployment):
```bash
bin/kamal setup             # Initial server setup
bin/kamal deploy            # Deploy application
bin/kamal app logs          # View application logs
```

The Dockerfile is production-optimized and uses Thruster as the web server (exposes port 80).

## Architecture Notes

### Solid* Stack
This application uses Rails' new "Solid" gems that replace traditional infrastructure dependencies:
- **Solid Queue** replaces Redis/Sidekiq for background jobs
- **Solid Cache** replaces Redis/Memcached for caching
- **Solid Cable** replaces Redis for Action Cable

All three use SQLite as their backing store, making the application simpler to deploy and manage.

### Frontend Architecture
- **Turbo** provides SPA-like navigation without writing JavaScript
- **Stimulus** for lightweight JavaScript interactions
- **Tailwind CSS** for utility-first styling
- **Importmap** for JavaScript modules (no Node.js build step required)

### Test Organization
Tests follow Rails conventions:
- `test/models/` - Model tests
- `test/controllers/` - Controller tests
- `test/integration/` - Integration tests
- `test/system/` - End-to-end browser tests (Capybara + Selenium)
- `test/helpers/` - Helper tests
- `test/mailers/` - Mailer tests

## Code Style

This project uses **rubocop-rails-omakase** - the official Rails code style guide. Run `bin/rubocop` before committing changes.
