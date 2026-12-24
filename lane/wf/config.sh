# wf/config.sh: settings for the wf scripts, read by bash.
CLAUDE_MIN_VERSION=2.1.354      # what the models in models.conf need; the lane script was checked on 2.1.294
WEEKLY_STOP=80                  # wf doctor stops at this weekly usage, in percent
ENV_CHECKS=(                    # commands that exit 0 when that part of the environment is fine
  "pg_isready -h 127.0.0.1 -p 5432"
)
REPOS=( "api" "web" )          # in a fixed order: base commits and heads list one commit per repo, in this order
RISK_PATHS=( "src/auth/**" "src/billing/**" "**/*Policy.*" )      # risk files, as git :(glob) pathspecs
RISK_CODE=( "src/**" )                                           # the code the permission rule scans
RISK_CONTENT='authorize\(|\.can\(|hasPermission|@PreAuthorize'   # permission checks, an extended regex, any case
# Add what your wf/gate needs: the repos, the commands, the lanes folder.
