Extension { #name : 'ZdcSocketStream' }

{ #category : '*Yjs-WebSocket' }
ZdcSocketStream >> sendAtOnce: aByteArray [
	"Answer how many of the bytes the network took. Nothing may wait in my buffer."

	^ socket ifNil: [ 0 ] ifNotNil: [ socket sendAtOnce: aByteArray ]
]
