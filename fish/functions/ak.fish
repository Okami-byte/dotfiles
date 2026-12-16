function ak --description 'Run a command with ANTHROPIC_API_KEY read from 1Password (Touch ID)'
    if test (count $argv) -eq 0
        echo "usage: ak <command> [args...]   e.g. ak pi, ak uv run script.py" >&2
        return 2
    end
    set -l key (op read -n "op://Private/Anthropic API/credential"); or return 1
    env ANTHROPIC_API_KEY=$key $argv
end
