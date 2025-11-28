# Conversation: Integrating Anthropic API into Basic Agent

**Date:** 2025-11-28
**Topic:** Adding LLM integration to the basic agent using raw Anthropic API calls (no SDK)

---

## Initial Request

> **User:** I want to expand @agent.rb to use an LLM during the THINK step. Let's use the Antropic API without an SDK - I want to use raw JSON. Step 2 should then query the LLM and return the response to step 3. `CLAUDE_API_KEY` is available via dotenv.

**Assistant:** I'll help you expand the agent to use the Anthropic API during the THINK step. Let me break this down into what we need to do:

**Reasoning:**
- We need to make HTTP requests to the Anthropic API
- We'll use Ruby's built-in `net/http` and `json` libraries
- We need to load the API key from environment variables using dotenv
- The THINK step will send the conversation history to Claude and get a response
- We should maintain conversation history to provide context

### Implementation

Updated `agent.rb` with the following changes:

```ruby
require 'net/http'
require 'json'
require 'dotenv/load'

# Simplified agent demonstrating the listen-think-do loop
class Agent
  ANTHROPIC_API_URL = 'https://api.anthropic.com/v1/messages'
  ANTHROPIC_VERSION = '2023-06-01'
  MODEL = 'claude-3-5-sonnet-20241022'

  def initialize
    @api_key = ENV['CLAUDE_API_KEY']
    raise "CLAUDE_API_KEY not found in environment" unless @api_key

    @conversation_history = []
  end

  def run
    puts "Agent started. Type 'exit' to quit.\n\n"

    loop do
      # 1. LISTEN - Get user input
      print "user > "
      user_input = gets.chomp
      break if user_input.downcase == 'exit'

      # Add user message to conversation history
      @conversation_history << { role: 'user', content: user_input }

      # 2. THINK - Query the LLM
      puts "\n... thinking ...\n\n"
      response = query_claude

      # 3. DO - Display the response
      puts "agent > #{response}\n\n"

      # Add assistant response to conversation history
      @conversation_history << { role: 'assistant', content: response }
    end

    puts "\nAgent stopped."
  end

  private

  def query_claude
    uri = URI(ANTHROPIC_API_URL)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true

    request = Net::HTTP::Post.new(uri.path)
    request['Content-Type'] = 'application/json'
    request['x-api-key'] = @api_key
    request['anthropic-version'] = ANTHROPIC_VERSION

    request.body = {
      model: MODEL,
      max_tokens: 1024,
      messages: @conversation_history
    }.to_json

    response = http.request(request)

    if response.code == '200'
      parsed = JSON.parse(response.body)
      parsed['content'][0]['text']
    else
      "Error: #{response.code} - #{response.body}"
    end
  rescue StandardError => e
    "Error querying Claude: #{e.message}"
  end
end
```

**Key Changes:**

1. **Required Libraries** (lines 1-3):
   - `net/http` for making HTTP requests
   - `json` for JSON parsing
   - `dotenv/load` to load environment variables from .env file

2. **Constants** (lines 7-9):
   - API endpoint URL
   - Anthropic API version header
   - Model selection (Claude 3.5 Sonnet)

3. **Initialize Method** (lines 11-16):
   - Loads the API key from environment variables
   - Initializes conversation history to maintain context across turns

4. **Enhanced THINK Step** (line 32):
   - Now calls `query_claude` instead of just printing "thinking"

5. **New `query_claude` Method** (lines 46-72):
   - Constructs HTTP POST request with proper headers
   - Sends conversation history as JSON
   - Extracts the text response from Claude's JSON response
   - Includes error handling for API failures

6. **Conversation History** (lines 28, 38):
   - Maintains the full conversation context so Claude can reference previous messages

---

## Testing and Setup

> **User:** Does this work?

**Assistant:** Let me test if the agent works by running it...

Discovered two issues:
1. **Missing dotenv gem** - There's no Gemfile, so the `dotenv` gem isn't installed
2. **Background test won't work** for interactive input anyway

### Created Gemfile

```ruby
source 'https://rubygems.org'

gem 'dotenv'
```

Ran `bundle install` to install the dotenv gem successfully.

Verified that:
- `.env` file exists
- `CLAUDE_API_KEY` variable is configured

The setup is complete. The code should work when running:

```bash
ruby main.rb
```

The agent will:
1. Listen for user input
2. Send it to Claude via the Anthropic API
3. Display Claude's response

---

## Fixing Model Name Issues

> **User:** I get the error "Error: 404 - {"type":"error","error":{"type":"not_found_error","message":"model: claude-3-5-sonnet-20241022"}}"

**Assistant:** The model name is incorrect. Let me fix it...

First attempt: Updated to `claude-3-5-sonnet-20240620`

> **User:** Error: 404 - {"type":"error","error":{"type":"not_found_error","message":"model: claude-3-5-sonnet-20240620"},"request_id":"req_011CVaP9nNbDKWLYYSi8jJZ6"}

**Assistant:** Let me look up the correct model names from the Anthropic API documentation...

After checking the official Anthropic documentation, I discovered that **Claude 3.5 Sonnet has been superseded by newer models**.

### Current Available Models

According to the official documentation:
- **Claude Sonnet 4.5** (latest): `claude-sonnet-4-5-20250929`
- **Claude Sonnet 4** (legacy): `claude-sonnet-4-20250514`
- **Claude Sonnet 3.7** (legacy): `claude-3-7-sonnet-20250219`

### Final Fix

Updated agent.rb line 9:

```ruby
MODEL = 'claude-sonnet-4-5-20250929'
```

This uses the latest Claude Sonnet 4.5 model, which should work correctly.

---

## Summary

Successfully integrated the Anthropic API into the basic agent with the following features:

1. **Raw HTTP/JSON Implementation**: Used Ruby's built-in `net/http` and `json` libraries without any SDK
2. **Environment Configuration**: Set up dotenv gem to load API keys from `.env` file
3. **Conversation Context**: Maintains full conversation history for multi-turn interactions
4. **Error Handling**: Includes proper error handling for API failures
5. **Latest Model**: Uses Claude Sonnet 4.5 (`claude-sonnet-4-5-20250929`)

The agent now implements a complete listen-think-do loop:
- **LISTEN**: Captures user input from terminal
- **THINK**: Sends conversation to Claude API and receives intelligent response
- **DO**: Displays the response and updates conversation history

All code uses raw JSON without any SDK dependencies, as requested.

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

user > What is the airspeed velocity of an unladen swallow?

... thinking ...

agent > The classic Monty Python question!

The answer depends: **African or European swallow?**

But if you want actual numbers: A European swallow (*Hirundo rustica*) has been estimated to have a cruising airspeed of roughly **20-24 mph (32-39 km/h)** when unladen.

This comes from an informal but often-cited analysis that considered the bird's wing loading, body mass (around 20 grams), and flight patterns. Of course, the "unladen" specification (carrying no coconuts) is key to the reference!

user > exit

Agent stopped.
