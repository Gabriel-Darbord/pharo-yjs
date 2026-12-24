"
I answer the request that begins a WebSocket, and make a YWebSocket of the connection.
"
Class {
	#name : 'YWebSocketResponse',
	#superclass : 'ZnWebSocketResponse',
	#category : 'Yjs-WebSocket-Server',
	#package : 'Yjs-WebSocket',
	#tag : 'Server'
}

{ #category : 'accessing' }
YWebSocketResponse >> useConnection: aStream [

	self continuation value: (YWebSocket onStream: aStream)
]
