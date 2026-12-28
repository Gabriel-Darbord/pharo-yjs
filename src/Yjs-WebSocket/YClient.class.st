"
I keep a document the same as the one with the same name at a server, a YServer or one for y-websocket. When the connection breaks I connect again, and both ends get what they missed. Until then the document can be changed as always.

```smalltalk
| document client |
document := YDocument new.
client := YClient document: document url: 'ws://localhost:1234' name: 'notes'.
client awareness localStateAt: 'name' put: 'Ada'.
client connect.
(document getText: 'text') add: 'Hello'.
client disconnect
```

The changes of others are made in a process of mine. An observer that touches the user interface defers what it does there, and a program that reads the document while I am connected does it in `document critical: [ ... ]`.

The time to the next attempt doubles until `maximumDelay` milliseconds. A server that closes with a code from 4400 to 4499 says that there is no use in trying again.
"
Class {
	#name : 'YClient',
	#superclass : 'Object',
	#instVars : [
		'url',
		'name',
		'query',
		'document',
		'awareness',
		'peer',
		'ticker',
		'shouldConnect',
		'status',
		'attempts',
		'maximumDelay',
		'maximumMessageSize',
		'lastError',
		'announcer',
		'turn'
	],
	#category : 'Yjs-WebSocket-Client',
	#package : 'Yjs-WebSocket',
	#tag : 'Client'
}

{ #category : 'instance creation' }
YClient class >> document: aDocument url: aString name: aName [
	"The client begins with connect. aString is the address of the server and aName the name of the document there."

	^ self new
		  setDocument: aDocument url: aString name: aName;
		  yourself
]

{ #category : 'accessing' }
YClient >> awareness [
	"Answer who is at the document. What I say there of this copy, the others see."

	^ awareness
]

{ #category : 'private' }
YClient >> beStatus: aSymbol [

	status = aSymbol ifTrue: [ ^ self ].
	status := aSymbol.
	announcer announce: ((YClientStatusChanged client: self)
			 status: aSymbol;
			 yourself)
]

{ #category : 'running' }
YClient >> breakConnection [
	"End the connection as a network that fails does. I connect again. This is for tests."

	peer ifNotNil: [ :current | current webSocket break ]
]

{ #category : 'running' }
YClient >> connect [
	"Connect in a process of mine, and again whenever the connection ends."

	document critical: [
			| current |
			shouldConnect ifTrue: [ ^ self ].
			shouldConnect := true.
			attempts := 0.
			current := turn := turn + 1.
			ticker := [ self tick: current ] forkAt: Processor userSchedulingPriority named: 'Yjs client awareness'.
			awareness localState ifNil: [ awareness localState: OrderedDictionary new ].
			[ self run: current ] forkAt: Processor lowIOPriority named: 'Yjs client' ]
]

{ #category : 'running' }
YClient >> disconnect [
	"End the connection and do not begin it again. The process that serves it takes leave of the server by itself, and what it still reads is not for me any more."

	document critical: [
			| last |
			shouldConnect ifFalse: [ ^ self ].
			self stopConnecting.
			last := peer.
			self noteEnd.
			last ifNotNil: [ last close ] ]
]

{ #category : 'accessing' }
YClient >> document [

	^ document
]

{ #category : 'initialization' }
YClient >> initialize [

	super initialize.
	shouldConnect := false.
	turn := 0.
	status := #disconnected.
	attempts := 0.
	maximumDelay := 2500.
	maximumMessageSize := 64 * 1024 * 1024.
	query := OrderedDictionary new.
	announcer := Announcer new
]

{ #category : 'accessing' }
YClient >> isConnected [

	^ status = #connected
]

{ #category : 'private' }
YClient >> isCurrent: anInteger [
	"Answer whether the process of this turn is to go on. Each `connect` begins a turn, and the process of the one before may need a moment to end."

	^ shouldConnect and: [ turn = anInteger ]
]

{ #category : 'testing' }
YClient >> isServedBy: aPeer [
	"Answer whether aPeer is the end of my present connection. One that I have left may still have a message in its hands."

	^ peer == aPeer
]

{ #category : 'accessing' }
YClient >> isSynced [
	"Answer whether my document got what the server had when the connection began."

	^ peer isNotNil and: [ peer isSynced ]
]

{ #category : 'accessing' }
YClient >> lastError [
	"Answer why the last attempt failed, or nil."

	^ lastError
]

{ #category : 'accessing' }
YClient >> maximumDelay [
	"Answer the longest time between two attempts, in milliseconds."

	^ maximumDelay
]

{ #category : 'accessing' }
YClient >> maximumDelay: anInteger [

	maximumDelay := anInteger
]

{ #category : 'accessing' }
YClient >> maximumMessageSize [

	^ maximumMessageSize
]

{ #category : 'accessing' }
YClient >> maximumMessageSize: anInteger [

	maximumMessageSize := anInteger
]

{ #category : 'accessing' }
YClient >> name [

	^ name
]

{ #category : 'private' }
YClient >> noteEnd [
	"The others may still be there, but I do not know it any more."

	peer := nil.
	awareness removeAll: (awareness clients copyWithout: awareness clientId) origin: self.
	self beStatus: #disconnected
]

{ #category : 'private' }
YClient >> noteEndOf: aWebSocketOrNil at: anInteger [
	"The connection of this turn is over. Whoever hears of it may disconnect me, or connect me anew: then the rest is for the next turn."

	self noteEnd.
	aWebSocketOrNil ifNil: [ ^ self ].
	((self isCurrent: anInteger) and: [ aWebSocketOrNil closeCode between: 4400 and: 4499 ]) ifFalse: [ ^ self ].
	self stopConnecting.
	self noteRefusal: aWebSocketOrNil closeCode reason: aWebSocketOrNil closeReason
]

{ #category : 'private' }
YClient >> noteRefusal: anInteger reason: aString [

	announcer announce: ((YClientRefused client: self)
			 code: anInteger reason: aString;
			 yourself)
]

{ #category : 'private' }
YClient >> noteSynced [

	attempts := 0.
	announcer announce: (YClientSynced client: self)
]

{ #category : 'private' }
YClient >> openWebSocket [

	YSocket makeRoomFor: 1.
	^ (YWebSocket to: self url config: [ :http |
				   http
					   timeout: 10;
					   enforceHttpSuccess: false ])
		  maximumMessageSize: maximumMessageSize;
		  yourself
]

{ #category : 'printing' }
YClient >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: self url;
		space;
		nextPutAll: status;
		nextPut: $)
]

{ #category : 'accessing' }
YClient >> queryAt: aString put: aValue [
	"Add a value to the address, such as a token that the server asks for. It is used from the next connection on."

	^ query at: aString put: aValue
]

{ #category : 'running' }
YClient >> release [
	"I am not needed any more. My document goes on without me."

	self disconnect.
	document stopTelling: self.
	awareness stopTelling: self
]

{ #category : 'private' }
YClient >> run: anInteger [

	[ self tellConnecting: anInteger ] whileTrue: [
			self runConnection: anInteger.
			(self isCurrent: anInteger) ifTrue: [
					attempts := attempts + 1.
					(((2 raisedTo: (attempts min: 20)) * 100 min: maximumDelay) max: 1) milliSeconds wait ] ]
]

{ #category : 'private' }
YClient >> runConnection: anInteger [
	"Serve one connection until it ends. I may have been disconnected while it began: then it is no longer wanted."

	| webSocket mine |
	lastError := nil.
	[
		webSocket := self openWebSocket.
		mine := YClientPeer client: self webSocket: webSocket.
		(self take: mine at: anInteger) ifFalse: [ ^ webSocket refuseWith: 1000 reason: '' ].
		mine run ]
		on: Error
		do: [ :error | (self isCurrent: anInteger) ifTrue: [ lastError := error ] ].
	document critical: [ (self isCurrent: anInteger) ifTrue: [ self noteEndOf: webSocket at: anInteger ] ]
]

{ #category : 'private' }
YClient >> send: anUpdatedEvent [

	| current |
	current := peer.
	(current isNotNil and: [ anUpdatedEvent isNewFor: current ]) ifTrue: [ current sendUpdate: anUpdatedEvent update ]
]

{ #category : 'private' }
YClient >> sendStates: anAwarenessEvent [
	"What the server told is not sent back to it, but for my own state: when it says that I am gone, I answer that I am not."

	| current told |
	current := peer.
	(current isNil or: [ self == anAwarenessEvent origin ]) ifTrue: [ ^ self ].
	told := anAwarenessEvent clients.
	current == anAwarenessEvent origin ifTrue: [ told := told select: [ :each | each = awareness clientId ] ].
	told ifNotEmpty: [ current sendStatesOf: told ]
]

{ #category : 'initialization' }
YClient >> setDocument: aDocument url: aString name: aName [

	document := aDocument.
	url := aString.
	name := aName.
	awareness := YAwareness on: aDocument.
	document whenUpdatedDo: [ :event | self send: event ] for: self.
	awareness whenUpdatedDo: [ :event | self sendStates: event ] for: self
]

{ #category : 'accessing' }
YClient >> status [
	"Answer #connecting, #connected or #disconnected."

	^ status
]

{ #category : 'private' }
YClient >> stopConnecting [
	"The ticker may be the one who disconnects me, when it finds that somebody is gone. Then it ends by itself."

	shouldConnect := false.
	ticker == Processor activeProcess ifFalse: [ ticker terminate ]
]

{ #category : 'events' }
YClient >> stopTelling: anObject [
	"End the subscriptions of anObject."

	announcer unsubscribe: anObject
]

{ #category : 'private' }
YClient >> take: aPeer at: anInteger [
	"Talk to this peer from now on, and answer true. When I was disconnected in the meantime, answer false."

	^ document critical: [
			  (self isCurrent: anInteger) and: [
					  peer := aPeer.
					  self beStatus: #connected.
					  self isCurrent: anInteger ] ]
]

{ #category : 'private' }
YClient >> tellConnecting: anInteger [
	"Answer whether this turn is still to go on. Whoever hears that I connect may disconnect me."

	^ document critical: [
			  (self isCurrent: anInteger) and: [
					  self beStatus: #connecting.
					  self isCurrent: anInteger ] ]
]

{ #category : 'private' }
YClient >> tick: anInteger [
	"The others see from my state that I am still here, and I see from theirs who is not."

	[
		3 seconds wait.
		self isCurrent: anInteger ] whileTrue: [ awareness refresh ]
]

{ #category : 'accessing' }
YClient >> url [
	"Answer the address that I connect to, with the name of the document."

	| address |
	address := url asZnUrl copy.
	(name substrings: '/') do: [ :each | address addPathSegment: each ].
	query keysAndValuesDo: [ :key :value | address queryAt: key put: value ].
	^ address
]

{ #category : 'running' }
YClient >> waitUntilSynced [
	"Wait until my document has what the server has. After ten seconds that is an error."

	self waitUntilSynced: 10 seconds
]

{ #category : 'running' }
YClient >> waitUntilSynced: aDuration [

	| deadline |
	deadline := DateAndTime now + aDuration.
	[ self isSynced ] whileFalse: [
			DateAndTime now > deadline ifTrue: [ ConnectionTimedOut signal: 'The server did not send the document' ].
			10 milliSeconds wait ]
]

{ #category : 'events' }
YClient >> whenRefusedDo: aBlock [
	"Evaluate aBlock with a YClientRefused when the server does not want me."

	^ announcer when: YClientRefused do: aBlock for: aBlock receiver
]

{ #category : 'events' }
YClient >> whenStatusChangedDo: aBlock [
	"Evaluate aBlock with a YClientStatusChanged when the connection begins or ends."

	^ announcer when: YClientStatusChanged do: aBlock for: aBlock receiver
]

{ #category : 'events' }
YClient >> whenSyncedDo: aBlock [
	"Evaluate aBlock with a YClientSynced each time that a new connection brought what was missing."

	^ announcer when: YClientSynced do: aBlock for: aBlock receiver
]
