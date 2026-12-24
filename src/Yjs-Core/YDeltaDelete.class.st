"
I delete the next `length` elements.
"
Class {
	#name : 'YDeltaDelete',
	#superclass : 'YDeltaOperation',
	#instVars : [
		'length'
	],
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'instance creation' }
YDeltaDelete class >> length: anInteger [

	^ self new
		  setLength: anInteger;
		  yourself
]

{ #category : 'private' }
YDeltaDelete >> addLength: anInteger [

	length := length + anInteger
]

{ #category : 'converting' }
YDeltaDelete >> amount [

	^ length
]

{ #category : 'applying' }
YDeltaDelete >> applyAt: aPosition inUnits: aBoolean [

	aPosition delete: (aBoolean
			 ifTrue: [ length ]
			 ifFalse: [ aPosition unitsForNext: length ])
]

{ #category : 'testing' }
YDeltaDelete >> isDelete [

	^ true
]

{ #category : 'accessing' }
YDeltaDelete >> length [

	^ length
]

{ #category : 'converting' }
YDeltaDelete >> name [

	^ 'delete'
]

{ #category : 'initialization' }
YDeltaDelete >> setLength: anInteger [

	(anInteger isInteger and: [ anInteger >= 0 ]) ifFalse: [ YValueError signal: 'A length must be a whole number from 0 on' ].
	length := anInteger
]
