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


llm_client = LLMClient.new(api_key: ENV['CLAUDE_API_KEY'])

tools = [
  FindFilesTool.new,
  ReadFileTool.new
]

Agent.new(logger: logger, llm_client: llm_client, tools: tools).run
