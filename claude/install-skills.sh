#!/bin/bash

# Third-party skills are gitignored: the skills CLI installs them to ~/.agents/skills and links them into ~/.claude/skills.
npx -y skills add emilkowalski/skills -g -a claude-code -y
npx -y skills add mattpocock/skills -g -a claude-code -y -s diagnosing-bugs grilling
