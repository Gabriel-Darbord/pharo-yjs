"
I tell that something happened to the connection of a YClient. My subclasses say what.
"
Class {
	#name : 'YClientEvent',
	#superclass : 'Announcement',
	#instVars : [
		'client'
	],
	#category : 'Yjs-WebSocket-Client',
	#package : 'Yjs-WebSocket',
	#tag : 'Client'
}

{ #category : 'instance creation' }
YClientEvent class >> client: aClient [

	^ self new
		  setClient: aClient;
		  yourself
]

{ #category : 'accessing' }
YClientEvent >> client [

	^ client
]

{ #category : 'initialization' }
YClientEvent >> setClient: aClient [

	client := aClient
]
