"
I hold an object that stands in a text as one element, such as a picture.
"
Class {
	#name : 'YContentEmbed',
	#superclass : 'YContent',
	#instVars : [
		'value'
	],
	#category : 'Yjs-Core-Contents',
	#package : 'Yjs-Core',
	#tag : 'Contents'
}

{ #category : 'instance creation' }
YContentEmbed class >> value: aValue [

	^ self new setValue: aValue
]

{ #category : 'obfuscating' }
YContentEmbed >> obfuscateWith: anObfuscator [

	value := OrderedDictionary new
]

{ #category : 'accessing' }
YContentEmbed >> ref [

	^ 5
]

{ #category : 'initialization' }
YContentEmbed >> setValue: aValue [

	value := aValue
]

{ #category : 'evaluating' }
YContentEmbed >> value [

	^ value
]

{ #category : 'accessing' }
YContentEmbed >> values [

	^ { value }
]

{ #category : 'writing' }
YContentEmbed >> writeOn: anEncoder from: offset [

	anEncoder writeJson: value
]
