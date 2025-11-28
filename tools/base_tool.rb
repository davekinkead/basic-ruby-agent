# Base class for all tools
# Tools encapsulate both their definition (schema) and implementation (execute logic)
# Provides a DSL for declaratively defining tools
class BaseTool
  class << self
    def tool_name(name = nil)
      name ? @tool_name = name : @tool_name
    end

    def tool_description(desc = nil)
      name ? @tool_description = name : @tool_description
    end

    def input_property(name, type:, description:, required: false)
      @input_properties ||= {}
      @required_properties ||= []

      @input_properties[name] = {
        type: type,
        description: description
      }

      @required_properties << name.to_s if required
    end

    def input_properties
      @input_properties || {}
    end

    def required_properties
      @required_properties || []
    end
  end

  def name
    self.class.tool_name
  end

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

  def execute(input)
    raise NotImplementedError, "Subclasses must implement 'execute'"
  end
end
