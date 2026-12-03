# Data Debug Shell

Database and queue clients behind one alias-based connect command.

## Quick Start

```bash
# With direnv
echo 'use flake "github:lov3g00d/seashells#data-debug"' > .envrc
direnv allow

# Or directly
nix develop 'github:lov3g00d/seashells#data-debug'

# Or only the helper
nix run 'github:lov3g00d/seashells#connect-db' -- local-pg
```

Then:

```bash
connect-db                             # fzf picker over configured aliases
connect-db local-pg                    # connect by alias
connect-db events -C -t orders -o -5   # extra args go to the client
connect-db help                        # full help
```

## Configuration

Aliases live in `~/.config/seashells/connect-db.conf` (honours `XDG_CONFIG_HOME`, override the path with `CONNECT_DB_CONFIG`). One alias per line, `<alias> <url>`, `#` starts a comment:

```
local-pg     postgresql://postgres@localhost:5432/postgres
local-mysql  mysql://root@localhost:3306/app
cache        redis://localhost:6379/0
events       kafka://localhost:9092
```

The URL scheme picks the client:

| Scheme | Client |
|--------|--------|
| `postgres://`, `postgresql://` | `pgcli` |
| `mysql://` | `mycli` |
| `redis://`, `rediss://` | `redis-cli -u` |
| `kafka://host:port` | `kcat -b`, lists cluster metadata (`-L`) unless you pass args |

The URL is passed on the client's command line, so keep passwords out of the file and use `~/.pgpass` or `~/.my.cnf` instead.

## Tools Included

- Postgres: `pgcli`
- MySQL: `mycli`
- Redis: `redis-cli`
- Kafka: `kcat` (built without Avro support)
- Utils: `jq`, `fzf`, `curl`, `git`, `starship`
