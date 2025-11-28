#!/usr/bin/env ruby

# Main entry point for the basic agent system

require 'dotenv/load'
require_relative 'agent'
require_relative 'logger'
require_relative 'llm_client'
require_relative 'tools/find_files_tool'
require_relative 'tools/read_file_tool'

logger = Logger.new

logger.info "="*50
logger.info "Basic Agentic System (Pure Ruby)"
logger.info "="*50
logger.info "\nThis demonstrates the listen-think-do loop:"
logger.info "  1. LISTEN - Get user input"
logger.info "  2. THINK - Process the input"
logger.info "  3. DO - Respond to the user"
logger.info "="*50
logger.blank_line

# Create dependencies
api_key = ENV['CLAUDE_API_KEY']
raise "CLAUDE_API_KEY not found in environment" unless api_key

llm_client = LLMClient.new(api_key: api_key)

# Create tools
tools = [
  FindFilesTool.new,
  ReadFileTool.new
]

# Create and run the agent
agent = Agent.new(logger: logger, llm_client: llm_client, tools: tools)
agent.run
