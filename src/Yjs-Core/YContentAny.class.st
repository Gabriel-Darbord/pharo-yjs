"
I hold values: numbers, texts, arrays and so on. See YValue.
"
Class {
	#name : 'YContentAny',
	#superclass : 'YContent',
	#instVars : [
		'values'
	],
	#category : 'Yjs-Core-Contents',
	#package : 'Yjs-Core',
	#tag : 'Contents'
}

{ #category : 'instance creation' }
YContentAny class >> readFrom: aDecoder [
	"The length may be wrong, so I trust it only as far as there are values."

	| values |
	values := OrderedCollection new: 4.
	aDecoder readLength timesRepeat: [ values add: (self readValueFrom: aDecoder) ].
	^ self new setValues: values
]

{ #category : 'reading' }
YContentAny class >> readValueFrom: aDecoder [

	^ aDecoder readAny
]

{ #category : 'instance creation' }
YContentAny class >> value: anObject [

	^ self new setValues: ((OrderedCollection new: 1)
			   add: anObject;
			   yourself)
]

{ #category : 'instance creation' }
YContentAny class >> values: aCollection [

	^ self new setValues: aCollection asOrderedCollection
]

{ #category : 'joining' }
YContentAny >> isMergeable [

	^ true
]

{ #category : 'accessing' }
YContentAny >> length [

	^ values size
]

{ #category : 'joining' }
YContentAny >> mergeWith: aContent [

	values addAllLast: aContent values
]

{ #category : 'obfuscating' }
YContentAny >> obfuscateWith: anObfuscator [

	values := values collect: [ :each | anObfuscator count ]
]

{ #category : 'copying' }
YContentAny >> postCopy [

	super postCopy.
	values := values copy
]

{ #category : 'accessing' }
YContentAny >> ref [

	^ 8
]

{ #category : 'initialization' }
YContentAny >> setValues: anOrderedCollection [

	values := anOrderedCollection
]

{ #category : 'joining' }
YContentAny >> splitAt: anInteger [

	| right |
	right := self class values: (values allButFirst: anInteger).
	values := values first: anInteger.
	^ right
]

{ #category : 'accessing' }
YContentAny >> values [

	^ values
]

{ #category : 'writing' }
YContentAny >> writeOn: anEncoder from: offset [

	anEncoder writeLength: values size - offset.
	offset + 1 to: values size do: [ :index | self writeValue: (values at: index) on: anEncoder ]
]

{ #category : 'writing' }
YContentAny >> writeValue: aValue on: anEncoder [

	anEncoder writeAny: aValue
]
