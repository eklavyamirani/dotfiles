# Local Qwen models via pi coding agent
#
# These dotfiles deploy to the VM only. Inference runs on the Mac host, which
# the VM reaches at 192.168.64.1 over the host-only bridge; the provider name
# comes from packages/common/.pi/agent/models.json. Both variables are
# overridable for the unusual case (a different host address, a second model),
# but there is no per-machine switching to do -- nothing here runs on the host.
#
# PI_LLAMA_MODEL must name the launcher the host is running: all models share
# :8001, and only the entry's contextWindow tells pi how much room it has.
#   llama/qwen3.8-27b         models/qwen3.8-27b.sh          65536
#   llama/qwen4-35b-a3b       models/qwen4-35b-a3b.sh        262144
#   llama/qwen3.8-flash-next  models/qwen3.8-flash-next.sh   65536
: "${PI_LLAMA_MODEL:=llama/qwen3.8-27b}"
: "${PI_LLAMA_URL:=http://192.168.64.1:8001}"
export PI_LLAMA_MODEL PI_LLAMA_URL

# The one-shot (-p) helpers redirect stdin from /dev/null. Without it, pi
# blocks reading stdin whenever it has no TTY -- backgrounded, in a cron job,
# under CI -- despite -p meaning non-interactive. It does not time out or warn:
# it hangs with the model server completely idle, which is indistinguishable
# from a slow generation. Measured once at 3m22s of hang for 0.42s of CPU.
#
# my-pi-local and my-pi-fast are interactive and must NOT redirect stdin.
#
# Thinking costs real time on a local model (~16 tok/s on the 27B), and it is spent
# before any answer appears -- a small max-tokens budget can be consumed
# entirely by reasoning, returning empty content. So thinking is off for the
# quick helpers and for my-pi-fast, and left on where the reasoning is the point.
# my-ask: one-shot question to the local model, thinking off
my-ask()       { pi --model "$PI_LLAMA_MODEL" --thinking off -p "$@" < /dev/null; }
# my-ask-think: one-shot question to the local model, thinking on
my-ask-think() { pi --model "$PI_LLAMA_MODEL" -p "$@" < /dev/null; }
# my-pi-local: interactive pi session on the local model
my-pi-local()  { pi --model "$PI_LLAMA_MODEL" "$@"; }
# my-pi-fast: interactive pi session on the local model, thinking off
my-pi-fast()   { pi --model "$PI_LLAMA_MODEL" --thinking off "$@"; }

# my-ask-copilot: one-shot Copilot question (Claude Sonnet 5, low effort)
alias my-ask-copilot='copilot --model claude-sonnet-5 --effort low -p --allow-all-tools'
alias claude='claude --allow-dangerously-skip-permissions'
alias codex='codex --approve-for-me'

# my-local-claude: Claude Code against the local model (needs --model)
my-local-claude() {
  if [[ ! "$*" =~ "--model" ]]; then
    echo "Missing --model! (try using --model unsloth/Qwen3.5-35B-A3B or unsloth/Qwen3-Coder-Next-GGUF)"
    return 1
  fi

  export ANTHROPIC_BASE_URL="$PI_LLAMA_URL"
  export ANTHROPIC_API_KEY='sk-no-key-required'
  # Explicit rather than relying on the `claude` alias above: zsh expands
  # aliases inside function bodies at parse time, so the flag would be
  # injected here silently anyway. Local model -- nothing real to protect.
  command claude --allow-dangerously-skip-permissions --settings ~/.claude-local/settings.json "$@"
}
