package usage

import "time"

// flyxExtractor reads flyx responses. Flyx sends the standard OpenAI usage
// block (prompt_tokens, completion_tokens, total_tokens, prompt_tokens_details
// .cached_tokens) with no extra fields, so it parses the same way as the API
// extractor. The Anthropic Messages API is handled by the same reader, keyed
// off the path.
type flyxExtractor struct{}

func (flyxExtractor) newParser(path string, start time.Time) usageParser {
	return apiExtractor{}.newParser(path, start)
}
