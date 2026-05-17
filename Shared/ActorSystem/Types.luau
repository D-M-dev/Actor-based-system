--!strict

export type MessagePriority = "Low" | "Normal" | "High" | "Critical"

export type Message = {
	id: string,
	kind: string,
	payload: any,
	sender: ActorRef?,
	priority: MessagePriority,
	timestamp: number,
	replyTo: string?,
	correlationId: string?,
}

export type MessageHandler = (self: ActorContext, message: Message) -> ()

export type LifecycleHook = (self: ActorContext) -> ()

export type ActorDefinition = {
	name: string,
	initialState: { [string]: any }?,
	handlers: { [string]: MessageHandler },
	onStart: LifecycleHook?,
	onStop: LifecycleHook?,
	onRestart: LifecycleHook?,
	onError: ((self: ActorContext, message: Message, err: any) -> ())?,
	mailboxCapacity: number?,
	restartStrategy: RestartStrategy?,
}

export type RestartStrategy = {
	maxRestarts: number,
	withinSeconds: number,
	backoffSeconds: number,
}

export type ActorContext = {
	ref: ActorRef,
	state: { [string]: any },
	system: ActorSystem,
	logger: Logger,
	send: (target: ActorRef, kind: string, payload: any, priority: MessagePriority?) -> (),
	reply: (message: Message, payload: any) -> (),
	request: (target: ActorRef, kind: string, payload: any, timeout: number?) -> (boolean, any),
	spawn: (definition: ActorDefinition) -> ActorRef,
	stop: () -> (),
}

export type ActorRef = {
	id: string,
	name: string,
	send: (self: ActorRef, kind: string, payload: any, priority: MessagePriority?) -> (),
	request: (self: ActorRef, kind: string, payload: any, timeout: number?) -> (boolean, any),
	isAlive: (self: ActorRef) -> boolean,
	stop: (self: ActorRef) -> (),
}

export type ActorSystem = {
	spawn: (self: ActorSystem, definition: ActorDefinition) -> ActorRef,
	register: (self: ActorSystem, name: string, ref: ActorRef) -> (),
	resolve: (self: ActorSystem, name: string) -> ActorRef?,
	broadcast: (self: ActorSystem, kind: string, payload: any) -> (),
	shutdown: (self: ActorSystem) -> (),
	deadLetters: () -> { Message },
	workerPool: (self: ActorSystem, name: string, size: number, definition: ActorDefinition) -> WorkerPool,
}

export type WorkerPool = {
	dispatch: (self: WorkerPool, kind: string, payload: any, priority: MessagePriority?) -> (),
	request: (self: WorkerPool, kind: string, payload: any, timeout: number?) -> (boolean, any),
	size: (self: WorkerPool) -> number,
	stop: (self: WorkerPool) -> (),
}

export type Logger = {
	debug: (self: Logger, message: string, ...any) -> (),
	info: (self: Logger, message: string, ...any) -> (),
	warn: (self: Logger, message: string, ...any) -> (),
	error: (self: Logger, message: string, ...any) -> (),
}

return nil
