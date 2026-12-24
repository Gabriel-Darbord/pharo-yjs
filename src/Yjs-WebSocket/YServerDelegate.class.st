"
I give the requests of a Zinc server to a YServer: a WebSocket goes to the document that its path names, and any other request to the pages of the server.
"
Class {
	#name : 'YServerDelegate',
	#superclass : 'ZnWebSocketDelegate',
	#instVars : [
		'server'
	],
	#category : 'Yjs-WebSocket-Server',
	#package : 'Yjs-WebSocket',
	#tag : 'Server'
}

{ #category : 'instance creation' }
YServerDelegate class >> server: aServer [

	^ self new
		  setServer: aServer;
		  yourself
]

{ #category : 'public' }
YServerDelegate >> handleRequest: aRequest [

	(self isValidWebSocketRequest: aRequest) ifFalse: [ ^ server pages handleRequest: aRequest ].
	(server isOriginAllowed: aRequest) ifFalse: [
			^ (ZnResponse statusLine: ZnStatusLine forbidden)
				  entity: (ZnEntity text: 'Pages from there may not connect to this server');
				  yourself ].
	^ self webSocketResponseForRequest: aRequest
]

{ #category : 'initialization' }
YServerDelegate >> setServer: aServer [

	server := aServer
]

{ #category : 'protocol' }
YServerDelegate >> webSocketResponseForRequest: aRequest [

	| response |
	response := super webSocketResponseForRequest: aRequest.
	^ YWebSocketResponse new
		  statusLine: response statusLine;
		  headers: response headers;
		  continuation: [ :webSocket | server serve: aRequest on: webSocket ];
		  yourself
]
