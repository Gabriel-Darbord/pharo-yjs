Extension { #name : 'YError' }

{ #category : '*Yjs-WebSocket' }
YError >> closeCode [
	"Answer the code with which a server ends the connection of a client that made me. From 4400 to 4499 it tells y-websocket not to try again."

	^ 4400
]
