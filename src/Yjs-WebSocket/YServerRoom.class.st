"
I am one document of a YServer with those who are connected to it. What one of them changes goes to the others.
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
		'isKept'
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
	"Answer how large my document will be at most after the update. One that makes it smaller is welcome in any case. The copy keeps all that my document has kept, and what the update deletes unless my document surely forgets it."

	| copy next |
	copy := YDocument new.
	copy
		isCollecting: false;
		applyUpdate: document asUpdate;
		isCollecting: document mayKeepDeleted not;
		applyUpdate: aByteArray.
	next := copy asUpdate size.
	next > (server maximumDocumentSize max: size) ifTrue: [ YLimitError signal: 'The document is too large' ].
	^ next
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
	"Answer whether somebody is connected, or a program here has my document."

	^ isKept or: [ connections isNotEmpty ]
]

{ #category : 'connections' }
YServerRoom >> keep [

	isKept := true
]

{ #category : 'connections' }
YServerRoom >> leave [
	"The server does not hold my document any more."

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
YServerRoom >> removeConnection: aConnection [

	document critical: [
			connections remove: aConnection ifAbsent: [ ^ self ].
			awareness removeAll: aConnection clients asArray origin: nil ]
]

{ #category : 'accessing' }
YServerRoom >> server [

	^ server
]

{ #category : 'initialization' }
YServerRoom >> setServer: aServer name: aString document: aDocument [

	server := aServer.
	name := aString.
	document := aDocument.
	connections := OrderedCollection new.
	isKept := false.
	size := aDocument asUpdate size.
	awareness := YAwareness on: aDocument.
	awareness leave.
	document whenUpdatedDo: [ :event | self spread: event ] for: self.
	awareness whenUpdatedDo: [ :event | self spreadStates: event ] for: self
]

{ #category : 'spreading' }
YServerRoom >> spread: anUpdatedEvent [
	"Send a change to all who may not know it. A change of the server itself was not counted before."

	(connections includes: anUpdatedEvent origin) ifFalse: [ size := size + (anUpdatedEvent update size * YUpdateGrowth bytesOfPart) ].
	connections do: [ :each | (anUpdatedEvent isNewFor: each) ifTrue: [ each sendUpdate: anUpdatedEvent update ] ]
]

{ #category : 'spreading' }
YServerRoom >> spreadStates: anAwarenessEvent [
	"Send the states to all. Whoever told one gets it back: y-websocket sees from it that the connection is alive."

	self noteStates: anAwarenessEvent.
	connections do: [ :each | each sendStatesOf: anAwarenessEvent clients ]
]
