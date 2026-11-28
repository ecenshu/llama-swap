package usage

import "time"

// flyxExtractor reads flyx responses. Flyx sends the standard OpenAI usage
// block (prompt_tokens, completion_tokens, total_tokens, prompt_tokens_details
// .cached_tokens) with no extra fields, so it parses the same way as the API
// extractor. Rates are not reported by flyx, so they are derived from the
// wall-clock duration: prefill counts uncached prompt tokens and decode is
// the whole output over the full request. The Anthropic Messages API is
// handled by the same reader, keyed off the path.
type flyxExtractor struct{}

func (flyxExtractor) newParser(path string, start time.Time) usageParser {
	return &flyxParser{
		apiParser: apiParser{start: start, read: apiReaderFor(path), api: newAPIUsage()},
	}
}

type flyxParser struct {
	apiParser
}

func (p *flyxParser) usage() Usage {
	u := p.apiParser.usage()
	secs := time.Since(p.start).Seconds()
	if secs > 0 && u.Found {
		input := u.Tokens.InputTokens
		if cached := u.Tokens.CachedTokens; cached > 0 {
			input -= cached
		}
		if input > 0 && u.Tokens.PromptPerSecond < 0 {
			u.Tokens.PromptPerSecond = float64(input) / secs
		}
		if u.Tokens.OutputTokens > 0 && u.Tokens.TokensPerSecond < 0 {
			u.Tokens.TokensPerSecond = float64(u.Tokens.OutputTokens) / secs
		}
	}
	return u
}
