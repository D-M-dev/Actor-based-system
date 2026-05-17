# ActorSystem

A strict-typed, actor-based backend framework for Roblox written in Luau. It
brings the message-passing concurrency model used by Erlang, Akka and Orleans
to Roblox game servers, with first-class support for mailboxes, supervision,
worker pools and async request/response.

## Features

- Actor lifecycle (`onStart`, `onStop`, `onRestart`, `onError`)
- Isolated state per actor — no shared mutable globals
- Priority mailbox queue with configurable capacity
- Request / response with timeout
- Supervisor with restart strategy (max restarts, time window, backoff)
- Dead letter queue for failed and unhandled messages
- Round-robin worker pools for parallel workloads
- Async task scheduler (`schedule`, `every`, `defer`)
- Strict Luau typing (`--!strict`) across the entire codebase
- Zero external dependencies

## Project Layout

```
src/
├── Shared/
│   └── ActorSystem/
│       ├── init.luau            -- public entry point
│       ├── Types.luau           -- shared type definitions
│       ├── Core/
│       │   ├── Actor.luau
│       │   ├── DeadLetterQueue.luau
│       │   ├── Mailbox.luau
│       │   ├── Message.luau
│       │   ├── Registry.luau
│       │   ├── Scheduler.luau
│       │   ├── Supervisor.luau
│       │   ├── System.luau
│       │   └── WorkerPool.luau
│       ├── Utils/
│       │   ├── Logger.luau
│       │   ├── PriorityQueue.luau
│       │   ├── Signal.luau
│       │   └── Uuid.luau
│       └── Tests/
│           ├── Runner.luau
│           ├── PriorityQueue.spec.luau
│           ├── Mailbox.spec.luau
│           └── System.spec.luau
└── Server/
    ├── RunTests.server.luau
    └── Examples/
        ├── PingPong.server.luau
        ├── RequestResponse.server.luau
        └── WorkerPoolExample.server.luau
```

## Installation

The framework is a pure-Luau module. Drop the `ActorSystem` folder into
`ReplicatedStorage` (or anywhere reachable from your scripts) and require it.

This repository ships with a Rojo project file (`ActorSystem.project.json`)
that maps `src/Shared` → `ReplicatedStorage` and `src/Server` →
`ServerScriptService`.

```bash
rojo serve ActorSystem.project.json
```

## Quick Start

```lua
local ActorSystem = require(game.ReplicatedStorage.ActorSystem)

local system = ActorSystem.createSystem({ name = "Game" })

local counter = system:spawn({
    name = "Counter",
    initialState = { value = 0 },
    handlers = {
        increment = function(self, message)
            self.state.value += message.payload or 1
            self.logger:info("value is now " .. self.state.value)
        end,
    },
})

counter:send("increment", 5)
counter:send("increment", 3, "High")
```

## Defining an Actor

```lua
local definition: ActorSystem.ActorDefinition = {
    name = "Inventory",
    initialState = { items = {} },
    mailboxCapacity = 256,
    restartStrategy = {
        maxRestarts = 3,
        withinSeconds = 60,
        backoffSeconds = 0.5,
    },
    onStart = function(self)
        self.logger:info("inventory started")
    end,
    onStop = function(self)
        self.logger:info("inventory stopped")
    end,
    handlers = {
        add = function(self, message)
            table.insert(self.state.items, message.payload)
        end,
        list = function(self, message)
            self.reply(message, self.state.items)
        end,
    },
}
```

## Sending Messages

```lua
actor:send("kind", payload)
actor:send("kind", payload, "Critical")
```

Priorities: `"Low"`, `"Normal"`, `"High"`, `"Critical"`.

From inside a handler use `self.send(target, kind, payload, priority?)` so the
sender is attached to the message automatically.

## Request / Response

```lua
local items = system:spawn({
    name = "Items",
    handlers = {
        get = function(self, message)
            self.reply(message, { "sword", "shield" })
        end,
    },
})

task.spawn(function()
    local ok, result = items:request("get", nil, 2)
    print(ok, result)
end)
```

Inside an actor handler use `self.request(target, kind, payload, timeout?)`.

## Worker Pools

```lua
local pool = system:workerPool("Hashers", 4, {
    name = "Hasher",
    handlers = {
        hash = function(self, message)
            self.reply(message, computeHash(message.payload))
        end,
    },
})

pool:dispatch("hash", "hello")
local ok, result = pool:request("hash", "world", 1)
```

## Supervision

Every actor is watched by a `Supervisor`. If a handler errors, the failing
message is pushed to the dead letter queue and the actor is restarted with
fresh state, subject to its `restartStrategy`. When the restart budget is
exhausted, the actor is stopped permanently.

```lua
local letters = system:deadLetters()
for _, letter in letters do
    print(letter.kind, letter.payload.reason)
end
```

## Async Scheduling

```lua
local scheduler = system:scheduler()
scheduler:schedule(5, function() print("once after 5s") end)
local handle = scheduler:every(1, function() print("tick") end)
handle:cancel()
```

## Lifecycle

```lua
system:spawn(definition)        -- spawn an actor
system:register(name, ref)      -- expose by name
system:resolve(name)            -- look up by name
system:broadcast(kind, payload) -- send to every actor
system:shutdown()               -- stop everything
```

## Examples

- `src/Server/Examples/PingPong.server.luau` — two actors bouncing messages
- `src/Server/Examples/RequestResponse.server.luau` — synchronous-style calls
- `src/Server/Examples/WorkerPoolExample.server.luau` — parallel work via a pool

## Tests

`src/Server/RunTests.server.luau` runs the bundled spec files using the
lightweight runner in `Tests/Runner.luau`. Open the project with Rojo and run
the server to see results in the output window.

## Design Notes

- **One thread per actor.** A processing loop drains the mailbox in order; a
  handler that yields naturally suspends the actor until it resumes.
- **Isolated state.** `self.state` is unique to each actor. Sharing state
  requires explicit messages, which keeps concurrency reasoning local.
- **Backpressure.** When a mailbox is full, `send` returns `false`. The dead
  letter queue collects messages whose handlers crashed.
- **Supervision over rescue.** Handlers should not `pcall` everything; let the
  supervisor restart you with clean state — that's the point of the model.

## License

MIT
