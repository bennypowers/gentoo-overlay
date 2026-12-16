Don't simply default to packaging binaries for upstreams which ship a .deb, etc. Try to build from source.

Use `larry` cli to do most tasks

Occasionally advise the user to prune old packages: general rule is to keep n-2

To bump a package: first try `larry bump <pn> --verify-compile`.
If that fails
- check for patch files and migrate
- test compile
- only then commit.

bump commit convention: `bump(<pn>): <pv>`
commit messages for a single package should scope: `chore(<pn>): prune versions`

When asked to bump, try to remove patches where possible - maybe upstream fixed it since.

Before committing ebuild or metadata.xml changes, run `larry validate <cat/pn>`.
Fix every ERROR; for WARNs add a remote-id or set `upstream.check: false`.
