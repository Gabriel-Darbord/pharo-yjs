"
I show what a YText holds that is in no document yet. The shared types and the documents that were put into it are not mine, so I hold them like any other embedded object.

`singletons` has all of them, also those that were removed again: the text puts each into the document, and then removes it there.
"
Class {
	#name : 'YTextDraft',
	#superclass : 'YText',
	#instVars : [
		'singletons'
	],
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'private' }
YTextDraft >> attributeContentFor: anObject [

	^ self hidingSingleton: (super attributeContentFor: anObject)
]

{ #category : 'integration' }
YTextDraft >> claimPlacesOfElementsIn: aSet [

	singletons do: [ :each | each claimYjsPlaceIn: aSet ]
]

{ #category : 'private' }
YTextDraft >> contentFor: anObject [

	^ self hidingSingleton: (super contentFor: anObject)
]

{ #category : 'private' }
YTextDraft >> hidingSingleton: aContent [

	^ aContent singleton ifNil: [ aContent ] ifNotNil: [ :singleton | YContentEmbed value: (singletons add: singleton) ]
]

{ #category : 'initialization' }
YTextDraft >> initialize [

	super initialize.
	singletons := OrderedCollection new
]
