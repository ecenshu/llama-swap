package usage

import (
	"testing"

	"github.com/mostlygeek/llama-swap/internal/hint"
	"github.com/stretchr/testify/assert"
)

func TestUsage_Flyx_ChatCompletion(t *testing.T) {
	u := parseUsageFixture(t, hint.Flyx, "/v1/chat/completions", "flyx/chat_completion.json")
	assert.True(t, u.Found)
	assert.Equal(t, 16, u.Tokens.InputTokens)
	assert.Equal(t, 5, u.Tokens.OutputTokens)
	assert.Equal(t, 0, u.Tokens.CachedTokens)
	assert.Equal(t, -1, u.Tokens.ReasoningTokens)
	assert.Equal(t, -1.0, u.Tokens.PromptPerSecond)
	assert.Equal(t, -1.0, u.Tokens.TokensPerSecond)
	assert.Equal(t, -1, u.Tokens.DraftTokens)
	assert.Equal(t, -1, u.Tokens.DraftAccTokens)
}

func TestUsage_Flyx_ChatCompletionStream(t *testing.T) {
	u := parseUsageFixture(t, hint.Flyx, "/v1/chat/completions", "flyx/chat_completion_stream.sse")
	assert.True(t, u.Found)
	assert.Equal(t, 16, u.Tokens.InputTokens)
	assert.Equal(t, 5, u.Tokens.OutputTokens)
	assert.Equal(t, 0, u.Tokens.CachedTokens)
	assert.Equal(t, -1, u.Tokens.ReasoningTokens)
	assert.Equal(t, -1.0, u.Tokens.PromptPerSecond)
	assert.Equal(t, -1.0, u.Tokens.TokensPerSecond)
}

func TestUsage_Flyx_Messages(t *testing.T) {
	u := parseUsageFixture(t, hint.Flyx, "/v1/messages", "flyx/messages.json")
	assert.True(t, u.Found)
	assert.Equal(t, 16, u.Tokens.InputTokens)
	assert.Equal(t, 5, u.Tokens.OutputTokens)
	assert.Equal(t, 0, u.Tokens.CachedTokens)
	assert.Equal(t, -1, u.Tokens.ReasoningTokens)
	assert.Equal(t, -1.0, u.Tokens.PromptPerSecond)
	assert.Equal(t, -1.0, u.Tokens.TokensPerSecond)
}
