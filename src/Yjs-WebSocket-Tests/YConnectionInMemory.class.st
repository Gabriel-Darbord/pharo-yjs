"
I am a connection for the tests of a YWebSocket. It reads my bytes, and what it sends is forgotten.
"
Class {
	#name : 'YConnectionInMemory',
	#superclass : 'ReadStream',
	#category : 'Yjs-WebSocket-Tests',
	#package : 'Yjs-WebSocket-Tests'
}

{ #category : 'instance creation' }
YConnectionInMemory class >> webSocketOn: aByteArray [
	"Answer a YWebSocket that reads these bytes."

	| stream |
	stream := self on: aByteArray.
	^ YWebSocket new
		  instVarNamed: #stream put: stream;
		  instVarNamed: #writer put: (YFrameWriter on: stream);
		  yourself
]

{ #category : 'sending' }
YConnectionInMemory >> sendAtOnce: aByteArray [

	^ aByteArray size
]
