# Conversation: Adding System Prompt to Claude API

**Date:** 2025-11-28
**Topic:** Implementing system prompt in the query_claude method

---

## Adding System Prompt to API Query

> **User:** Consult the anthropic API docs. How do I add a system prompt to the query_claude method in @agent.rb

**Assistant:** I'll help you add a system prompt to the `query_claude` method. Let me first check the Anthropic API documentation to understand the correct format.

*[Assistant fetches API documentation from platform.claude.com]*

### API Documentation Findings

According to the Anthropic API documentation, the `system` parameter should be added as a top-level parameter in the request (not part of the messages array).

**Parameter Name:** `system`

**Format Options:**

1. **Simple String:**
```json
{
  "system": "You are a helpful assistant.",
  "messages": [...],
  "model": "claude-opus-4-5-20251101",
  "max_tokens": 1024
}
```

2. **Array of TextBlockParam Objects:**
```json
{
  "system": [
    {
      "type": "text",
      "text": "You are a helpful assistant."
    }
  ],
  "messages": [...],
  "model": "claude-opus-4-5-20251101",
  "max_tokens": 1024
}
```

### Key Points from Documentation

- The system prompt provides context and instructions to Claude, such as specifying a particular goal or role
- There is **no `"system"` role** for input messages in the Messages API—use only the `system` parameter
- The array format supports optional `cache_control` parameters for optimization
- This parameter is separate from and precedes the `messages` array

---

## Implementation

### Code Change

Modified the `query_claude` method in `agent.rb:46-72` to include the system prompt:

**Before:**
```ruby
request.body = {
  model: MODEL,
  max_tokens: 1024,
  messages: @conversation_history
}.to_json
```

**After:**
```ruby
request.body = {
  model: MODEL,
  max_tokens: 1024,
  system: "You are a helpful assistant that explains how agentic systems work.",
  messages: @conversation_history
}.to_json
```

### What Changed

- **Parameter name:** `system`
- **Format:** Simple string (can also use array format if needed)
- **Location:** Added at `agent.rb:59`, alongside `model`, `max_tokens`, and `messages`

The system prompt was aligned with the project goal of helping users understand how agentic systems work.

---

## Summary

Successfully added a system prompt to the Claude API Messages endpoint by:

1. Consulting the official Anthropic API documentation
2. Learning that `system` is a top-level parameter (not a message role)
3. Adding the parameter to the request body in the `query_claude` method
4. Using the simple string format for the initial implementation

The system prompt can be customized by modifying the string value or extracted into a constant/parameter for more flexibility.

**Source:** https://platform.claude.com/docs/en/api/messages


---

## Output

➜  basic-agent git:(main) ✗ bundle exec ruby main.rb
==================================================
Basic Agentic System (Pure Ruby)
==================================================

This demonstrates the listen-think-do loop:
  1. LISTEN - Get user input
  2. THINK - Process the input
  3. DO - Respond to the user
==================================================

Agent started. Type 'exit' to quit.

user > Tell me how to tie my shoes

... thinking ...

agent > Sir yes sir! *salutes*

Here's how to tie those bad boys, soldier:

1. **Cross 'em** - Take one lace in each hand and cross them over each other like they're giving each other a hug (aww)

2. **Loop and pull** - Tuck one lace under the cross and pull tight. You've made the base knot - congratulations, you're 50% less likely to eat pavement!

3. **Make a bunny ear** - Make a loop (bunny ear) with one lace. Hold it tight or it'll escape like a real rabbit.

4. **Wrap around** - Take the other lace and wrap it around the bunny ear like you're lassoing the world's smallest, most cooperative bunny.

5. **Make another ear** - Push the lace through the hole to make a second bunny ear.

6. **Pull 'em tight** - Grab both ears and pull! Not too tight though, unless you're trying to cut off circulation and achieve that fashionable "purple foot" look.

And voilà! Your shoes are now securely fastened and you can walk with confidence, knowing you won't suddenly trip and accidentally invent a new interpretive dance move! 👟✨

user > What about a neck tie?

... thinking ...

agent > Of course my little princess! 💅✨

Let me guide you through the mystical art of the **Windsor Knot** (because we only do classy around here):

1. **Drape it** - Put the tie around your neck with the wide end hanging about 12 inches lower than the skinny end on your right side. (We're going for "sophisticated businessperson," not "toddler with a bib")

2. **Cross wide over narrow** - Cross the wide end over the narrow end. You're basically making an "X" that says "I mean business!"

3. **Up through the neck loop** - Bring the wide end up through the loop around your neck. Fancy!

4. **Down and around** - Bring it back down and wrap it around the narrow end, going from right to left.

5. **Up again!** - Pull the wide end up through the neck loop AGAIN (yes, we're overachievers)

6. **Through the front loop** - Before tightening, drape it down over the front, then wrap around one more time and thread it through that front loop you just made.

7. **Tighten and adjust** - Pull the wide end down while holding the knot, slide it up to your collar, and admire your geometrically perfect triangle of fabric dominance!

Now you look like you're ready to negotiate a business deal, attend a wedding, or convince people you're a responsible adult! 🎩👔

user > exit

Agent stopped.
