"
I show what a YText holds that is in no document yet. The shared types that were put into it are not mine, so I hold them like any other embedded object.
"
Class {
	#name : 'YTextDraft',
	#superclass : 'YText',
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'private' }
YTextDraft >> attributeContentFor: anObject [

	^ self hidingTypes: (super attributeContentFor: anObject)
]

{ #category : 'private' }
YTextDraft >> contentFor: anObject [

	^ self hidingTypes: (super contentFor: anObject)
]

{ #category : 'private' }
YTextDraft >> hidingTypes: aContent [

	^ aContent type ifNil: [ aContent ] ifNotNil: [ :type | YContentEmbed value: type ]
]
