"
I am the end of one connection of a YClient. A new connection has a new peer.
"
Class {
	#name : 'YClientPeer',
	#superclass : 'YPeer',
	#instVars : [
		'client',
		'webSocket'
	],
	#category : 'Yjs-WebSocket-Client',
	#package : 'Yjs-WebSocket',
	#tag : 'Client'
}

{ #category : 'instance creation' }
YClientPeer class >> client: aClient webSocket: aWebSocket [

	^ (self on: aClient document awareness: aClient awareness)
		  setClient: aClient webSocket: aWebSocket;
		  yourself
]

{ #category : 'receiving' }
YClientPeer >> beSynced [

	super beSynced.
	self isServing ifTrue: [ client noteSynced ]
]

{ #category : 'running' }
YClientPeer >> close [
	"Tell that my copy goes away, and end the connection."

	self send: self class awareness with: [ :writer | writer writeBytes: (awareness updateWithout: { awareness clientId }) ].
	webSocket close
]

{ #category : 'receiving' }
YClientPeer >> isServing [

	^ document critical: [ client isServedBy: self ]
]

{ #category : 'receiving' }
YClientPeer >> permissionDenied: aString [

	self isServing ifTrue: [ client noteRefusal: nil reason: aString ]
]

{ #category : 'receiving' }
YClientPeer >> receiveStates: aByteArray [

	self whileServing: [ super receiveStates: aByteArray ]
]

{ #category : 'receiving' }
YClientPeer >> receiveUpdate: aByteArray [
	"The client may have been disconnected since the message came. Then its document stays as it is."

	| update |
	update := YUpdate fromBytes: aByteArray.
	self whileServing: [ document apply: update origin: self ]
]

{ #category : 'running' }
YClientPeer >> run [
	"Say what my document has and who I am, then answer until the connection ends. My state goes out under a newer clock: when a connection broke, the server says to the others under the old one that I am gone."

	self sendStateVector.
	awareness renew.
	webSocket runWith: [ :bytes | self receive: bytes ]
]

{ #category : 'sending' }
YClientPeer >> send: aByteArray [

	webSocket isEnding ifFalse: [ webSocket sendBytes: aByteArray ]
]

{ #category : 'initialization' }
YClientPeer >> setClient: aClient webSocket: aWebSocket [

	client := aClient.
	webSocket := aWebSocket
]

{ #category : 'accessing' }
YClientPeer >> webSocket [

	^ webSocket
]

{ #category : 'receiving' }
YClientPeer >> whileServing: aBlock [
	"Evaluate aBlock if I still serve the client, which cannot leave me in the meantime."

	document critical: [ (client isServedBy: self) ifTrue: aBlock ]
]
