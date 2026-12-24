"
I tell what happened to one key: `action` is #add, #update or #delete, and `oldValue` is what was there before, or nil.
"
Class {
	#name : 'YKeyChange',
	#superclass : 'Object',
	#instVars : [
		'action',
		'oldValue'
	],
	#category : 'Yjs-Core-Events',
	#package : 'Yjs-Core',
	#tag : 'Events'
}

{ #category : 'instance creation' }
YKeyChange class >> action: aSymbol oldValue: aValue [

	^ self new setAction: aSymbol oldValue: aValue
]

{ #category : 'accessing' }
YKeyChange >> action [

	^ action
]

{ #category : 'accessing' }
YKeyChange >> oldValue [

	^ oldValue
]

{ #category : 'printing' }
YKeyChange >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: action;
		space;
		print: oldValue;
		nextPut: $)
]

{ #category : 'initialization' }
YKeyChange >> setAction: aSymbol oldValue: aValue [

	action := aSymbol.
	oldValue := aValue
]
