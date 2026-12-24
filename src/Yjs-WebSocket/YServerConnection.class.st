"
I am the end of a connection at the server. When the connection ends, the clients that came over it are no longer here.
"
Class {
	#name : 'YServerConnection',
	#superclass : 'YPeer',
	#instVars : [
		'room',
		'webSocket',
		'clients'
	],
	#category : 'Yjs-WebSocket-Server',
	#package : 'Yjs-WebSocket',
	#tag : 'Server'
}

{ #category : 'instance creation' }
YServerConnection class >> room: aRoom webSocket: aWebSocket [

	^ (self on: aRoom document awareness: aRoom awareness)
		  setRoom: aRoom webSocket: aWebSocket;
		  yourself
]

{ #category : 'accessing' }
YServerConnection >> clients [
	"Answer the numbers of the clients who came over me."

	^ clients
]

{ #category : 'running' }
YServerConnection >> close [
	"The server ends."

	webSocket closeWith: 1001 reason: 'The server ends'
]

{ #category : 'running' }
YServerConnection >> fail: anError with: anInteger reason: aString [

	room server note: anError.
	webSocket closeWith: anInteger reason: aString
]

{ #category : 'receiving' }
YServerConnection >> forgetStates: anAwarenessEvent [
	"These clients came over another connection. A client that connects again may be there before the server knows that its old connection is over."

	clients removeAllFoundIn: anAwarenessEvent clients
]

{ #category : 'running' }
YServerConnection >> handle: aByteArray [
	"Whoever sends bytes that are no message is sent away."

	[
		[ self receive: aByteArray ]
			on: YError
			do: [ :error | self fail: error with: error closeCode reason: error messageText ] ]
		on: Error
		do: [ :error | self fail: error with: 1011 reason: 'The server failed' ]
]

{ #category : 'receiving' }
YServerConnection >> noteStates: anAwarenessEvent [

	clients
		addAll: anAwarenessEvent added;
		addAll: anAwarenessEvent updated;
		removeAllFoundIn: anAwarenessEvent removed
]

{ #category : 'receiving' }
YServerConnection >> receiveUpdate: aByteArray [

	room applyUpdate: aByteArray from: self
]

{ #category : 'running' }
YServerConnection >> run [
	"Say what the document has and who is here, then answer until the other end goes."

	self
		sendStateVector;
		sendStates.
	webSocket runWith: [ :bytes | self handle: bytes ]
]

{ #category : 'sending' }
YServerConnection >> send: aByteArray [

	webSocket isEnding ifFalse: [ webSocket sendBytes: aByteArray ]
]

{ #category : 'initialization' }
YServerConnection >> setRoom: aRoom webSocket: aWebSocket [

	room := aRoom.
	webSocket := aWebSocket.
	clients := Set new
]
