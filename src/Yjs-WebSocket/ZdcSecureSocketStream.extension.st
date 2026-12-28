Extension { #name : 'ZdcSecureSocketStream' }

{ #category : '*Yjs-WebSocket' }
ZdcSecureSocketStream >> sendAtOnce: aByteArray [
	"Answer how many of the bytes the network took. Once they are encrypted all of them must go out, and that may take time. So I take none."

	^ 0
]
