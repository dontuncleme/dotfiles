#!/bin/sh
# Stop hook: holds the reply once while a server started from this session's Bash tool still listens.
# macOS has no /proc and ps hides the environment of other processes, so a server counts as ours when its parent chain
# reaches a shell that sources ~/.claude/shell-snapshots/ (how the Bash tool starts commands) and that shell's parent
# is this Claude process. MCP servers are Claude's children too, but not through such a shell.
# A server detached with nohup or setsid gets parent 1 once its shell exits, so it is not found.
# Each server is reported once per session: one I asked to keep running must not hold every later reply.
input=$(cat)
[ "$(printf '%s' "$input" | jq -r '.stop_hook_active')" = true ] && exit 0
session=$(printf '%s' "$input" | jq -r '.session_id // empty')
seen=${TMPDIR:-/tmp}/claude-servers-seen-$session

servers=$(lsof -nP -iTCP -sTCP:LISTEN -Fpn 2>/dev/null | HOOK_PID=$$ SEEN=$seen perl -e '
    my (%ports, $pid);
    while (<STDIN>) {
        $pid = $1 if /^p(\d+)/;
        $ports{$pid}{$1} = 1 if /^n.*:(\d+)$/;
    }
    exit unless %ports;

    my (%parent, %command);
    open my $ps, "-|", "ps", "-A", "-o", "pid=,ppid=,command=" or die "ps: $!";
    while (<$ps>) {
        my ($p, $pp, $c) = /^\s*(\d+)\s+(\d+)\s(.*)$/ or next;
        $parent{$p} = $pp;
        $command{$p} = $c;
    }

    my $claude = $ENV{CLAUDE_PID};
    for (my $p = $ENV{HOOK_PID}; !$claude && $p && $p > 1; $p = $parent{$p}) {
        $claude = $p if ($command{$p} // "") =~ m{^(?:\S*/)?claude(?:\s|$)};
    }
    exit unless $claude;

    my %seen;
    if (open my $in, "<", $ENV{SEEN}) {
        chomp(my @pids = <$in>);
        @seen{@pids} = ();
    }

    open my $out, ">>", $ENV{SEEN} or die "$ENV{SEEN}: $!";
    for my $server (sort { $a <=> $b } keys %ports) {
        next if exists $seen{$server};
        for (my $p = $parent{$server}; $p && $p > 1; $p = $parent{$p}) {
            next unless ($parent{$p} // 0) == $claude && index($command{$p}, "/.claude/shell-snapshots/") >= 0;
            print "PID $server, port ", join(",", sort keys %{ $ports{$server} }), ": $command{$server}\n";
            print $out "$server\n";
            last;
        }
    }')
[ -z "$servers" ] && exit 0

cat >&2 <<EOF
Kill the servers you started before you finish, unless I asked to keep one running. Kill by PID: pkill -f also
matches your own shell and kills it instead.
$servers
EOF
exit 2
