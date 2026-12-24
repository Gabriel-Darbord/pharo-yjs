"
I tell that states of a YAwareness came, changed or went. `added`, `updated` and `removed` are the numbers of the clients, and `origin` says who made the change: #local for the copy itself, #timeout for those who said nothing any more.
"
Class {
	#name : 'YAwarenessEvent',
	#superclass : 'Announcement',
	#instVars : [
		'awareness',
		'added',
		'updated',
		'removed',
		'origin'
	],
	#category : 'Yjs-Network-Awareness',
	#package : 'Yjs-Network',
	#tag : 'Awareness'
}

{ #category : 'instance creation' }
YAwarenessEvent class >> awareness: anAwareness added: added updated: updated removed: removed origin: anObject [

	^ self new
		  setAwareness: anAwareness
		  added: added
		  updated: updated
		  removed: removed
		  origin: anObject
]

{ #category : 'accessing' }
YAwarenessEvent >> added [

	^ added
]

{ #category : 'accessing' }
YAwarenessEvent >> awareness [

	^ awareness
]

{ #category : 'accessing' }
YAwarenessEvent >> clients [
	"Answer the numbers of all whose state came, changed or went."

	^ added , updated , removed
]

{ #category : 'accessing' }
YAwarenessEvent >> origin [

	^ origin
]

{ #category : 'accessing' }
YAwarenessEvent >> removed [

	^ removed
]

{ #category : 'private' }
YAwarenessEvent >> setAwareness: anAwareness added: addedClients updated: updatedClients removed: removedClients origin: anObject [

	awareness := anAwareness.
	added := addedClients asArray.
	updated := updatedClients asArray.
	removed := removedClients asArray.
	origin := anObject
]

{ #category : 'accessing' }
YAwarenessEvent >> updated [

	^ updated
]
