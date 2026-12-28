"
I am one document of a YServer with those who are connected to it. What one of them changes goes to the others.

The server makes me while it holds its `mutex`, and may not wait for my document then. So `getReady` does the part that needs the document, after the mutex. `users` counts those who are connected or about to be. The server changes it only under its mutex, and keeps me as long as there is one.
"
Class {
	#name : 'YServerRoom',
	#superclass : 'Object',
	#instVars : [
		'server',
		'name',
		'document',
		'awareness',
		'connections',
		'size',
		'isKept',
		'users'
	],
	#category : 'Yjs-WebSocket-Server',
	#package : 'Yjs-WebSocket',
	#tag : 'Server'
}

{ #category : 'instance creation' }
YServerRoom class >> server: aServer name: aString document: aDocument [

	^ self new
		  setServer: aServer name: aString document: aDocument;
		  yourself
]

{ #category : 'connections' }
YServerRoom >> addConnectionOn: aWebSocket [

	^ document critical: [ connections add: (YServerConnection room: self webSocket: aWebSocket) ]
]

{ #category : 'spreading' }
YServerRoom >> applyUpdate: aByteArray from: aConnection [
	"Take over a change, if my document does not become too large by it."

	| update |
	update := YUpdate fromBytes: aByteArray.
	document critical: [
			self checkSizeWith: update bytes: aByteArray.
			document apply: update origin: aConnection ]
]

{ #category : 'accessing' }
YServerRoom >> awareness [

	^ awareness
]

{ #category : 'spreading' }
YServerRoom >> checkSizeWith: anUpdate bytes: aByteArray [
	"Signal an error when my document would have too many bytes after the update. `size` is never less than what it has. It is measured again only when it says that there is too little room, and what the update really does is tried on a copy only when there still is."

	| growth |
	growth := aByteArray size + (YUpdateGrowth of: anUpdate in: document).
	(self hasRoomFor: growth) ifFalse: [ size := document asUpdate size ].
	size := (self hasRoomFor: growth)
		        ifTrue: [ size + growth ]
		        ifFalse: [ self checkedSizeAfter: aByteArray ]
]

{ #category : 'spreading' }
YServerRoom >> checkedSizeAfter: aByteArray [
	"Answer how large my document will be at most after the update. One that makes it smaller is welcome in any case."

	| next |
	next := (YTrialDocument of: document)
		        applyUpdate: aByteArray;
		        asUpdate.
	next size > (server maximumDocumentSize max: size) ifTrue: [ YLimitError signal: 'The document is too large' ].
	^ next size
]

{ #category : 'connections' }
YServerRoom >> closeConnections [

	(document critical: [ connections asArray ]) do: [ :each | each close ]
]

{ #category : 'accessing' }
YServerRoom >> connections [

	^ connections
]

{ #category : 'connections' }
YServerRoom >> dismiss [

	isKept := false
]

{ #category : 'accessing' }
YServerRoom >> document [

	^ document
]

{ #category : 'connections' }
YServerRoom >> enter [
	"Somebody is about to connect. The server does not let me go before exit."

	users := users + 1
]

{ #category : 'connections' }
YServerRoom >> exit [

	users := users - 1
]

{ #category : 'initialization' }
YServerRoom >> followDocument [

	| states |
	size := document asUpdate size.
	states := YAwareness on: document.
	states leave.
	document whenUpdatedDo: [ :event | self spread: event ] for: self.
	states whenUpdatedDo: [ :event | self spreadStates: event ] for: self.
	awareness := states
]

{ #category : 'initialization' }
YServerRoom >> getReady [
	"Follow my document. Whoever got me from the server sends this before anything else."

	awareness ifNotNil: [ ^ self ].
	document critical: [ awareness ifNil: [ self followDocument ] ]
]

{ #category : 'spreading' }
YServerRoom >> hasRoomFor: anInteger [

	^ size + anInteger <= server maximumDocumentSize
]

{ #category : 'accessing' }
YServerRoom >> isEmpty [
	"Answer whether nobody ever changed my document, and it keeps nothing for later."

	^ document stateVector isEmpty and: [ document isWaiting not ]
]

{ #category : 'accessing' }
YServerRoom >> isUsed [
	"Answer whether somebody is connected or about to be, or a program here has my document."

	^ isKept or: [ users > 0 ]
]

{ #category : 'connections' }
YServerRoom >> keep [

	isKept := true
]

{ #category : 'connections' }
YServerRoom >> leave [
	"The server does not hold my document any more."

	awareness ifNil: [ ^ self ].
	document stopTelling: self.
	awareness stopTelling: self
]

{ #category : 'accessing' }
YServerRoom >> name [

	^ name
]

{ #category : 'spreading' }
YServerRoom >> noteStates: anAwarenessEvent [
	"A client belongs to the connection that told of it last, and goes with it."

	(connections includes: anAwarenessEvent origin) ifFalse: [ ^ self ].
	connections do: [ :each |
			each == anAwarenessEvent origin
				ifTrue: [ each noteStates: anAwarenessEvent ]
				ifFalse: [ each forgetStates: anAwarenessEvent ] ]
]

{ #category : 'connections' }
YServerRoom >> refresh [

	awareness ifNotNil: [ awareness refresh ]
]

{ #category : 'connections' }
YServerRoom >> removeConnection: aConnection [

	document critical: [
			connections remove: aConnection ifAbsent: [ ^ self ].
			awareness removeAll: aConnection clients asArray origin: nil ]
]

{ #category : 'connections' }
YServerRoom >> serve: aWebSocket [
	"Talk with a client until it goes."

	| connection |
	connection := self addConnectionOn: aWebSocket.
	[ connection run ] ensure: [ self removeConnection: connection ]
]

{ #category : 'accessing' }
YServerRoom >> server [

	^ server
]

{ #category : 'initialization' }
YServerRoom >> setServer: aServer name: aString document: aDocument [
	"The server makes me while no other process may use its rooms, so I must not wait here for the document. The rest is done by getReady."

	server := aServer.
	name := aString.
	document := aDocument.
	connections := OrderedCollection new.
	users := 0.
	isKept := false
]

{ #category : 'spreading' }
YServerRoom >> spread: anUpdatedEvent [
	"Send a change to all who may not know it. A change of the server itself was not counted before."

	| message |
	(connections includes: anUpdatedEvent origin) ifFalse: [ size := size + (anUpdatedEvent update size * YUpdateGrowth bytesOfPart) ].
	message := YPeer messageWithUpdate: anUpdatedEvent update.
	connections do: [ :each | (anUpdatedEvent isNewFor: each) ifTrue: [ each send: message ] ]
]

{ #category : 'spreading' }
YServerRoom >> spreadStates: anAwarenessEvent [
	"Send the states to all. Whoever told one gets it back: y-websocket sees from it that the connection is alive."

	| message |
	self noteStates: anAwarenessEvent.
	message := YPeer messageWithStates: (awareness updateFor: anAwarenessEvent clients).
	connections do: [ :each | each send: message ]
]
