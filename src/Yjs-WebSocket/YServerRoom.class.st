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

{ #category : 'accessing' }
YServerRoom >> awareness [

	^ awareness
]

{ #category : 'spreading' }
YServerRoom >> checkSize: anInteger [
	"Signal an error when my document would have too many bytes with so many more. Its size is measured again only then, as what was deleted takes no place."

	size := size + anInteger.
	size <= server maximumDocumentSize ifTrue: [ ^ self ].
	size := document asUpdate size + anInteger.
	size <= server maximumDocumentSize ifTrue: [ ^ self ].
	size := size - anInteger.
	YLimitError signal: 'The document is too large'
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

{ #category : 'accessing' }
YServerRoom >> isEmpty [
	"Answer whether nobody ever changed my document."

	^ document stateVector isEmpty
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
	"Send a change to all but the one it is from."

	connections do: [ :each | each == anUpdatedEvent origin ifFalse: [ each sendUpdate: anUpdatedEvent update ] ]
]

{ #category : 'spreading' }
YServerRoom >> spreadStates: anAwarenessEvent [
	"Send the states to all. Whoever told one gets it back: y-websocket sees from it that the connection is alive."

	connections do: [ :each |
			each == anAwarenessEvent origin ifTrue: [ each noteStates: anAwarenessEvent ].
			each sendStatesOf: anAwarenessEvent clients ]
]
