Extension { #name : 'SocketStream' }

{ #category : '*Yjs-WebSocket' }
SocketStream >> sendAtOnce: aByteArray [
	"Answer how many of the bytes the network took. Nothing may wait in my buffer."

	^ socket sendAtOnce: aByteArray
]
