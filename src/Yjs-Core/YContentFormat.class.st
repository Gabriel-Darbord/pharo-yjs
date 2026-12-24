"
I change the formatting of a text from my place on: the attribute `key` has `value` for all the text behind me, until another of my kind says otherwise. A value of nil ends the attribute. I do not count in the length of the text.
"
Class {
	#name : 'YContentFormat',
	#superclass : 'YContent',
	#instVars : [
		'key',
		'value'
	],
	#category : 'Yjs-Core-Contents',
	#package : 'Yjs-Core',
	#tag : 'Contents'
}

{ #category : 'instance creation' }
YContentFormat class >> key: aString value: aValue [

	^ self new setKey: aString value: aValue
]

{ #category : 'applying' }
YContentFormat >> applyTo: aDictionary [
	"Put what I say into the attributes that hold behind me."

	value ifNil: [ aDictionary removeKey: key ifAbsent: [ ] ] ifNotNil: [ aDictionary at: key put: value ]
]

{ #category : 'integration' }
YContentFormat >> integrateItem: anItem in: aTransaction [

	anItem parent beFormatted
]

{ #category : 'testing' }
YContentFormat >> isCountable [

	^ false
]

{ #category : 'testing' }
YContentFormat >> isFormat [

	^ true
]

{ #category : 'applying' }
YContentFormat >> isIn: aDictionary [
	"Answer whether aDictionary says the same as I do. An attribute that it does not have is nil."

	^ YValue is: (aDictionary at: key ifAbsent: [ nil ]) flatSameAs: value
]

{ #category : 'applying' }
YContentFormat >> isIn: aDictionary ifAbsent: aBoolean [
	"Answer whether aDictionary says the same as I do, or aBoolean when it does not have the attribute."

	^ (aDictionary includesKey: key)
		  ifTrue: [ self isIn: aDictionary ]
		  ifFalse: [ aBoolean ]
]

{ #category : 'accessing' }
YContentFormat >> key [

	^ key
]

{ #category : 'obfuscating' }
YContentFormat >> obfuscateWith: anObfuscator [

	anObfuscator hidesFormatting ifFalse: [ ^ self ].
	key := anObfuscator formatKeyFor: key.
	value := anObfuscator formatValueFor: value
]

{ #category : 'accessing' }
YContentFormat >> ref [

	^ 6
]

{ #category : 'initialization' }
YContentFormat >> setKey: aString value: aValue [

	key := aString.
	value := aValue
]

{ #category : 'evaluating' }
YContentFormat >> value [

	^ value
]

{ #category : 'accessing' }
YContentFormat >> values [

	^ #(  )
]

{ #category : 'writing' }
YContentFormat >> writeOn: anEncoder from: offset [

	anEncoder
		writeKey: key;
		writeJson: value
]
