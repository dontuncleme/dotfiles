#!/bin/sh
# PreToolUse hook on Bash: denies any command that names a .env* or .private.zsh file
# (permissions.deny only covers the Read tool, and an "ask" in auto mode goes to the classifier, not to me).
# Asks before recursive force deletes (except literal paths inside a Claude scratchpad), bulk deletes through find, xargs or parallel,
# piping a download into a shell, sudo, and package installs that add a dependency.
# Also asks on flags that turn allow-listed read commands into writes or command runs:
# fd -x/-X, rg --pre, git diff/log/show --output.
# The delete rules know rm, unlink, shred and `sh -c '...rm...'`. A delete hidden deeper, like a script file, still passes.
# git push and friends are already covered by the ask list in settings.json.
input=$(cat)
command=$(printf '%s' "$input" | jq -r '.tool_input.command // empty')

if printf '%s' "$command" | perl -0777 -ne 'exit !/(?:^|[\s\/"\x27=<>])(?:\.env[\w.-]*|\.private\.zsh(?![\w.]))/'; then
    jq -n '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny",
        permissionDecisionReason: "\uf05e BLOCKED: secrets file access \uf05e Do not work around it. If safe, ask the user to run: ! <command>"}}'
    exit 0
fi

risk=$(printf '%s' "$command" | perl -0777 -ne '
    my $start = qr/(?:^|[;&|(`\n]|\$\()\s*(?:(?:then|do|else)\s+)?(?:rtk\s+)?/;
    # rm -rf passes only when every target is a literal path inside a Claude session scratchpad.
    my $scratch = qr{^(?:/private)?/tmp/claude-\d+/s/\d+/scratchpad(?:/[\w.*-]+)*/?$};
    while (/$start(?:\\?\/\S*\/)?rm\b([^;&|\n]*)/g) {
        my $args = $1;
        next unless $args =~ /\s(?:-[a-zA-Z]*r|--recursive)/ && $args =~ /\s(?:-[a-zA-Z]*f|--force)/;
        my ($opts, @targets) = (1);
        for my $t (split " ", $args) {
            if ($opts && $t eq "--") { $opts = 0; next }
            next if $opts && $t =~ /^-/;
            $t =~ s/^(["\x27])(.*)\1$/$2/;
            push @targets, $t;
        }
        my @unsafe = grep { !/$scratch/ || m{(?:^|/)\.\.(?:/|$)} } @targets;
        print "recursive force delete\n" if !@targets || @unsafe;
    }
    print "download piped into a shell\n" if /\b(?:curl|wget)\b[^;&\n]*\|\s*(?:sudo\s+)?(?:ba|z|da|k)?sh\b/;
    print "shell run on a downloaded script\n" if /\b(?:ba|z|da|k)?sh\s+(?:-c\s+["\x27]?\$\(|<\()\s*(?:curl|wget)\b/;
    print "sudo\n" if /$start sudo\b/x;
    print "fd running a command\n" if /$start(?:\S*\/)?fd\b[^;&|\n]*\s(?:-[xX]|--exec(?:-batch)?)(?=[\s=]|$)/;
    print "rg running a preprocessor\n" if /$start(?:\S*\/)?rg\b[^;&|\n]*\s--pre(?=[\s=])/;
    print "git writing output to a file\n" if /\bgit\b[^;&|\n]*\s--output(?=[\s=])/;
    my $deleter = qr/(?:\S*\/)?(?:rm|unlink|shred)(?![\w-])|(?:ba|z|da|k)?sh\s+-c\s+["\x27][^"\x27]*\b(?:rm|unlink|shred)\b/;
    print "find that deletes files\n" if /$start(?:\S*\/)?find\b(?:\x27[^\x27]*\x27|"[^"]*"|[^;&|\n\x27"])*\s(?:-delete\b|-(?:exec|ok)(?:dir)?\s+$deleter)/;
    print "file list piped into a delete\n" if /$start(?:xargs|parallel)(?:\s+-\S+(?:\s+[^\s-]\S*)?)*\s+$deleter/;
    # Naming a package adds a dependency. A bare install, or one from -r requirements.txt or -e ., only restores the existing ones.
    while (/$start(?:npm|pnpm|yarn|bun|pip3?|uv(?:\s+pip)?|poetry|cargo|go|brew|gem)\s+(?:install|i|add|get)\b([^;&|\n]*)/g) {
        my @words = split " ", $1;
        while (defined(my $word = shift @words)) {
            if ($word =~ /^(?:-[rec]|--(?:requirement|editable|constraint))$/) { shift @words; next }
            next if $word =~ /^-/;
            print "adds a dependency\n";
            last;
        }
    }
' | sort -u | paste -sd ',' -)
[ -z "$risk" ] && exit 0

jq -n --arg r "$risk" '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "ask",
    permissionDecisionReason: "!!! RISKY COMMAND: \($r) !!! Confirm before it runs."}}'
