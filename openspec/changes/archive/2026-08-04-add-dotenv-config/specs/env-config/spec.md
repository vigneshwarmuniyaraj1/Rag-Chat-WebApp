[ADDED]
# env-config

## Requirements

### Must Have
- The application MUST load configuration values from a local `.env` file at startup.
- The `.env` file MUST NOT be checked into version control.

### Should Have
- A `.env.example` file SHOULD be provided to document required variables.

### Won't Have
- Dynamic reloading of environment variables without restarting the application.

## Non-Functional
- **Security:** Credentials MUST be kept secure and out of git history.
