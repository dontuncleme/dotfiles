#!/bin/sh
# PreToolUse hook on Edit|Write|MultiEdit: asks before an edit adds a dependency to a manifest.
# bash-guard.sh asks on install commands, and this catches the same change made by editing the file.
# It compares dependency names before and after the edit, so version bumps and removals pass.
input=$(cat)
file=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')
case "${file##*/}" in
    package.json | Brewfile | Gemfile | requirements*.txt | go.mod | Cargo.toml | pyproject.toml | Package.swift) ;;
    *) exit 0 ;;
esac

added=$(printf '%s' "$input" | perl -MJSON::PP -0777 -e '
    binmode STDOUT, ":encoding(UTF-8)";

    sub deps {
        my ($name, $text) = @_;
        my %found;
        if ($name eq "package.json") {
            my $json = eval { JSON::PP->new->decode($text) } or return;
            for my $kind (qw(dependencies devDependencies peerDependencies optionalDependencies)) {
                $found{$_} = 1 for keys %{ ref $json->{$kind} eq "HASH" ? $json->{$kind} : {} };
            }
        } elsif ($name eq "Brewfile") {
            $found{"$1 $2"} = 1 while $text =~ /^\s*(brew|cask|tap|mas|vscode)\s+"([^"]+)"/mg;
        } elsif ($name eq "Gemfile") {
            $found{$1} = 1 while $text =~ /^\s*gem\s+["\x27]([^"\x27]+)/mg;
        } elsif ($name =~ /^requirements.*\.txt$/) {
            $found{lc $1} = 1 while $text =~ /^\s*([A-Za-z0-9][\w.-]*)/mg;
        } elsif ($name eq "go.mod") {
            # A require line alone or inside a require ( ) block. Module paths start with a domain.
            $found{$1} = 1 while $text =~ /^\s*(?:require\s+)?([a-z0-9-]+(?:\.[a-z0-9-]+)+\/\S+)\s+v\d/mg;
        } elsif ($name eq "Cargo.toml") {
            my $section = "";
            for (split /\n/, $text) {
                if (/^\s*\[([^\]]+)\]/) {
                    $section = $1;
                    $found{$1} = 1 if $section =~ /(?:^|\.)(?:dev-|build-)?dependencies\.([\w-]+)$/;
                    next;
                }
                $found{$1} = 1 if $section =~ /(?:^|\.)(?:dev-|build-)?dependencies$/ && /^\s*([\w-]+)\s*=/;
            }
        } elsif ($name eq "pyproject.toml") {
            my ($section, $in_list) = ("", 0);
            for (split /\n/, $text) {
                if (/^\s*\[([^\]]+)\]/) {
                    ($section, $in_list) = ($1, 0);
                    next;
                }
                if ($section =~ /^tool\.poetry\.(?:group\.[\w-]+\.)?(?:dev-)?dependencies$/) {
                    $found{lc $1} = 1 if /^\s*([\w.-]+)\s*=/;
                    next;
                }
                $in_list = 1 if $section eq "project" ? /^\s*dependencies\s*=\s*\[/
                    : $section =~ /^(?:project\.optional-dependencies|dependency-groups)$/ && /^\s*[\w-]+\s*=\s*\[/;
                next unless $in_list;
                $found{lc $1} = 1 while /["\x27]([A-Za-z0-9][\w.-]*)/g;
                # Extras like "httpx[cli]" hold a ], so only a ] outside quotes ends the list.
                (my $bare = $_) =~ s/"[^"]*"|\x27[^\x27]*\x27//g;
                $in_list = 0 if $bare =~ /\]/;
            }
        } elsif ($name eq "Package.swift") {
            $found{$1} = 1 while $text =~ /\.package\s*\([^)]*?\b(?:url|path|id)\s*:\s*"([^"]+)"/g;
        }

        return keys %found;
    }

    my $edit = decode_json(<STDIN>)->{tool_input};
    my $file = $edit->{file_path};
    my $name = $file =~ s{.*/}{}r;
    my $old = "";
    if (open my $in, "<:encoding(UTF-8)", $file) {
        local $/;
        $old = <$in>;
    }

    my $new = $old;
    if (defined $edit->{content}) {
        $new = $edit->{content};
    } else {
        for my $change ($edit->{edits} ? @{ $edit->{edits} } : ($edit)) {
            my ($from, $to) = ($change->{old_string} // "", $change->{new_string} // "");
            if ($change->{replace_all}) {
                $new =~ s/\Q$from\E/$to/g;
            } else {
                $new =~ s/\Q$from\E/$to/;
            }
        }
    }

    my %before = map { $_ => 1 } deps($name, $old);
    print join(", ", sort grep { !$before{$_} } deps($name, $new));
') || {
    echo "deps.sh failed, so the new-dependency check did not run." >&2
    exit 1
}
[ -z "$added" ] && exit 0

jq -n --arg reason "Edit to ${file##*/} adds a dependency: $added. CLAUDE.md says to ask before adding one." \
    '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "ask", permissionDecisionReason: $reason}}'
