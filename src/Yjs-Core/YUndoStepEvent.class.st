"
I tell what happened to one YUndoStep. `action` is #undo or #redo: what the step is good for. `changedTypes` are the types that the transaction changed.
"
Class {
	#name : 'YUndoStepEvent',
	#superclass : 'YUndoEvent',
	#instVars : [
		'step',
		'action',
		'origin',
		'changedTypes'
	],
	#category : 'Yjs-Core-Undo',
	#package : 'Yjs-Core',
	#tag : 'Undo'
}

{ #category : 'accessing' }
YUndoStepEvent >> action [

	^ action
]

{ #category : 'accessing' }
YUndoStepEvent >> changedTypes [

	^ changedTypes
]

{ #category : 'accessing' }
YUndoStepEvent >> origin [

	^ origin
]

{ #category : 'initialization' }
YUndoStepEvent >> setStep: aStep action: aSymbol origin: anObject changedTypes: aCollection [

	step := aStep.
	action := aSymbol.
	origin := anObject.
	changedTypes := aCollection
]

{ #category : 'accessing' }
YUndoStepEvent >> step [

	^ step
]
