"
I tell that a client is now #connecting, #connected or #disconnected.
"
Class {
	#name : 'YClientStatusChanged',
	#superclass : 'YClientEvent',
	#instVars : [
		'status'
	],
	#category : 'Yjs-WebSocket-Client',
	#package : 'Yjs-WebSocket',
	#tag : 'Client'
}

{ #category : 'accessing' }
YClientStatusChanged >> status [

	^ status
]

{ #category : 'accessing' }
YClientStatusChanged >> status: aSymbol [

	status := aSymbol
]
