"
I tell that the steps of a YUndoManager changed. My subclasses tell what happened.
"
Class {
	#name : 'YUndoEvent',
	#superclass : 'Announcement',
	#instVars : [
		'manager'
	],
	#category : 'Yjs-Core-Undo',
	#package : 'Yjs-Core',
	#tag : 'Undo'
}

{ #category : 'instance creation' }
YUndoEvent class >> manager: aManager [

	^ self new setManager: aManager
]

{ #category : 'accessing' }
YUndoEvent >> manager [

	^ manager
]

{ #category : 'initialization' }
YUndoEvent >> setManager: aManager [

	manager := aManager
]
