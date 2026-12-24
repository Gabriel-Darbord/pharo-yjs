"
I am one step to undo or redo: the elements that were inserted and those that were deleted, each as a YDeleteSet.

`meta` is a dictionary for whoever uses the YUndoManager, for instance to keep the cursor of that moment.
"
Class {
	#name : 'YUndoStep',
	#superclass : 'Object',
	#instVars : [
		'insertions',
		'deletions',
		'meta'
	],
	#category : 'Yjs-Core-Undo',
	#package : 'Yjs-Core',
	#tag : 'Undo'
}

{ #category : 'instance creation' }
YUndoStep class >> insertions: aDeleteSet deletions: anotherDeleteSet [

	^ self new setInsertions: aDeleteSet deletions: anotherDeleteSet
]

{ #category : 'accessing' }
YUndoStep >> addInsertions: aDeleteSet deletions: anotherDeleteSet [
	"Another change belongs to the same step."

	insertions := YDeleteSet merge: {
			              insertions.
			              aDeleteSet }.
	deletions := YDeleteSet merge: {
			             deletions.
			             anotherDeleteSet }
]

{ #category : 'accessing' }
YUndoStep >> deletions [

	^ deletions
]

{ #category : 'accessing' }
YUndoStep >> insertions [

	^ insertions
]

{ #category : 'accessing' }
YUndoStep >> meta [

	^ meta ifNil: [ meta := Dictionary new ]
]

{ #category : 'initialization' }
YUndoStep >> setInsertions: aDeleteSet deletions: anotherDeleteSet [

	insertions := aDeleteSet.
	deletions := anotherDeleteSet
]
