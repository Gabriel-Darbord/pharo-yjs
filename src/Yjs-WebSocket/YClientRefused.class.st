"
I tell that the server does not want a client, which does not try again by itself. `code` is between 4400 and 4499, or nil when the server only said why.
"
Class {
	#name : 'YClientRefused',
	#superclass : 'YClientEvent',
	#instVars : [
		'code',
		'reason'
	],
	#category : 'Yjs-WebSocket-Client',
	#package : 'Yjs-WebSocket',
	#tag : 'Client'
}

{ #category : 'accessing' }
YClientRefused >> code [

	^ code
]

{ #category : 'accessing' }
YClientRefused >> code: anInteger reason: aString [

	code := anInteger.
	reason := aString
]

{ #category : 'accessing' }
YClientRefused >> reason [

	^ reason
]
