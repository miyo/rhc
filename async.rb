def async(name)
  original = :"__async_#{name}"

  Object.class_eval do
    alias_method original, name

    define_method(name) do |*args, **kwargs|
      Ractor.new(original, args, kwargs) do |m, a, k|
        Object.new.__send__(m, *a, **k)
      end
    end

    private name, original
  end

  name
end

def await(task)
  task.respond_to?(:value) ? task.value : task.take
end
