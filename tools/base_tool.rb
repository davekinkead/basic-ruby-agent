# Base class for all tools
# Tools encapsulate both their definition (schema) and implementation (execute logic)
# Provides a DSL for declaratively defining tools
class BaseTool
  class << self
    # DSL method to set the tool name
    def tool_name(name = nil)
      if name
        @tool_name = name
      else
        @tool_name
      end
    end

    # DSL method to set the tool description
    def tool_description(desc = nil)
      if desc
        @tool_description = desc
      else
        @tool_description
      end
    end

    # DSL method to define input properties
    def input_property(name, type:, description:, required: false)
      @input_properties ||= {}
      @required_properties ||= []

      @input_properties[name] = {
        type: type,
        description: description
      }

      @required_properties << name.to_s if required
    end

    # Accessor for input properties
    def input_properties
      @input_properties || {}
    end

    # Accessor for required properties
    def required_properties
      @required_properties || []
    end
  end

  # Instance method: Returns the tool name
  def name
    self.class.tool_name
  end

  # Instance method: Returns the tool definition hash
  def definition
    {
      name: name,
      description: self.class.tool_description,
      input_schema: {
        type: 'object',
        properties: self.class.input_properties.transform_keys(&:to_s),
        required: self.class.required_properties
      }
    }
  end

  # Instance method: Executes the tool (must be implemented by subclasses)
  def execute(input)
    raise NotImplementedError, "Subclasses must implement 'execute'"
  end
end
