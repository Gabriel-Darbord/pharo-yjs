"
I tell what a transaction changed in a shared type and in the types inside of it. `events` holds a YEvent for each of them, those nearest to the target first.
"
Class {
	#name : 'YInsideEvent',
	#superclass : 'Announcement',
	#instVars : [
		'target',
		'events',
		'transaction'
	],
	#category : 'Yjs-Core-Events',
	#package : 'Yjs-Core',
	#tag : 'Events'
}

{ #category : 'instance creation' }
YInsideEvent class >> target: aType events: aCollection transaction: aTransaction [

	^ self new setTarget: aType events: aCollection transaction: aTransaction
]

{ #category : 'accessing' }
YInsideEvent >> events [

	^ events
]

{ #category : 'initialization' }
YInsideEvent >> setTarget: aType events: aCollection transaction: aTransaction [

	target := aType.
	events := aCollection.
	transaction := aTransaction
]

{ #category : 'accessing' }
YInsideEvent >> target [

	^ target
]

{ #category : 'accessing' }
YInsideEvent >> transaction [

	^ transaction
]
