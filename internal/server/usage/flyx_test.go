package usage

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/mostlygeek/llama-swap/internal/hint"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// parseFlyxFixture runs a recorded response through the extractor with the
// request started one second in the past, so derived rates are non-zero.
func parseFlyxFixture(t *testing.T, path, file string) Usage {
	t.Helper()
	body, err := os.ReadFile(filepath.Join("testdata", file))
	require.NoError(t, err)
	contentType := "application/json"
	if strings.HasSuffix(file, ".sse") {
		contentType = "text/event-stream"
	}
	usage, err := Extract(hint.Flyx, path, contentType, body, time.Now().Add(-time.Second))
	require.NoError(t, err)
	return usage
}

func TestUsage_Flyx_ChatCompletion(t *testing.T) {
	u := parseFlyxFixture(t, "/v1/chat/completions", "flyx/chat_completion.json")
	assert.True(t, u.Found)
	assert.Equal(t, 16, u.Tokens.InputTokens)
	assert.Equal(t, 5, u.Tokens.OutputTokens)
	assert.Equal(t, 0, u.Tokens.CachedTokens)
	assert.Equal(t, -1, u.Tokens.ReasoningTokens)
	assert.Greater(t, u.Tokens.PromptPerSecond, 0.0)
	assert.Greater(t, u.Tokens.TokensPerSecond, 0.0)
	assert.Equal(t, -1, u.Tokens.DraftTokens)
	assert.Equal(t, -1, u.Tokens.DraftAccTokens)
}

func TestUsage_Flyx_ChatCompletionStream(t *testing.T) {
	u := parseFlyxFixture(t, "/v1/chat/completions", "flyx/chat_completion_stream.sse")
	assert.True(t, u.Found)
	assert.Equal(t, 16, u.Tokens.InputTokens)
	assert.Equal(t, 5, u.Tokens.OutputTokens)
	assert.Equal(t, 0, u.Tokens.CachedTokens)
	assert.Equal(t, -1, u.Tokens.ReasoningTokens)
	assert.Greater(t, u.Tokens.PromptPerSecond, 0.0)
	assert.Greater(t, u.Tokens.TokensPerSecond, 0.0)
}

func TestUsage_Flyx_Messages(t *testing.T) {
	u := parseFlyxFixture(t, "/v1/messages", "flyx/messages.json")
	assert.True(t, u.Found)
	assert.Equal(t, 16, u.Tokens.InputTokens)
	assert.Equal(t, 5, u.Tokens.OutputTokens)
	assert.Equal(t, 0, u.Tokens.CachedTokens)
	assert.Equal(t, -1, u.Tokens.ReasoningTokens)
	assert.Greater(t, u.Tokens.PromptPerSecond, 0.0)
	assert.Greater(t, u.Tokens.TokensPerSecond, 0.0)
}
