class AsyncFuture
  def initialize(task)
    @task = task
    @done = false
  end

  def value
    unless @done
      begin
        @value = @task.respond_to?(:value) ?
          @task.value : @task.take
      rescue Ractor::RemoteError => e
        @error = e
      end
      @done = true
    end
    raise @error if @error
    @value
  end
end

module AsyncRuntime
  def self.spawn(receiver, name, args, kwargs)
    task = Ractor.new(receiver, name, args, kwargs) do |r, m, a, k|
      r.__send__(m, *a, **k)
    end
    AsyncFuture.new(task)
  end
end

def async(*args, &block)
  if block
    return AsyncFuture.new(Ractor.new(*args, &block))
  end

  raise ArgumentError unless args.size == 1
  name = args.first

  owner = is_a?(Module) ? self : Object

  unless name.is_a?(Symbol) &&
         /\A[a-zA-Z_]\w*[!?]?\z/.match?(name.to_s)
    raise ArgumentError, "unsupported async method"
  end

  original = :"__async_#{name}"

  visibility = if owner.private_method_defined?(name)
                 :private
               elsif owner.protected_method_defined?(name)
                 :protected
               else
                 :public
               end

  owner.__send__(:alias_method, original, name)

  owner.class_eval(<<~CODE)
    def #{name}(*args, **kwargs)
      ::AsyncRuntime.spawn(
        self, #{original.inspect}, args, kwargs
      )
    end
  CODE

  owner.__send__(visibility, name)
  owner.__send__(:private, original)

  name
end

def await(future)
  future.value
end

def __rhc_parallel_join(*futures)
  futures.map { |future| await(future) }
end
