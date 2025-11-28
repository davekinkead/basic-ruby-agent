require_relative '../tool'

# Simple calculator tool for basic arithmetic
class CalculatorTool < Tool
  def initialize
    @name = 'calculator'
  end

  def definition
    {
      name: 'calculator',
      description: 'Performs basic arithmetic operations (add, subtract, multiply, divide)',
      parameters: {
        type: 'object',
        properties: {
          operation: {
            type: 'string',
            description: 'The operation to perform',
            enum: ['add', 'subtract', 'multiply', 'divide']
          },
          a: {
            type: 'number',
            description: 'First number'
          },
          b: {
            type: 'number',
            description: 'Second number'
          }
        },
        required: ['operation', 'a', 'b']
      }
    }
  end

  def execute(arguments)
    operation = arguments['operation']
    a = arguments['a'].to_f
    b = arguments['b'].to_f

    result = case operation
    when 'add'
      a + b
    when 'subtract'
      a - b
    when 'multiply'
      a * b
    when 'divide'
      return "Error: Cannot divide by zero" if b == 0
      a / b
    else
      "Error: Unknown operation #{operation}"
    end

    result.to_s
  end
end
