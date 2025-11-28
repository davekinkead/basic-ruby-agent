#!/usr/bin/env ruby

# Main entry point for the basic agent system

require_relative 'agent'
require_relative 'logger'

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

# Create and run the agent
agent = Agent.new(logger: logger)
agent.run
