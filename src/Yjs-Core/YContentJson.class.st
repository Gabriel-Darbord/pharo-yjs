"
I hold values that are written as JSON. Old versions of Yjs wrote me, today YContentAny takes my place. I am read, and written back as I was.
"
Class {
	#name : 'YContentJson',
	#superclass : 'YContentAny',
	#category : 'Yjs-Core-Contents',
	#package : 'Yjs-Core',
	#tag : 'Contents'
}

{ #category : 'reading' }
YContentJson class >> readValueFrom: aDecoder [
	"JSON has no `undefined`, so Yjs writes the bare word."

	| json |
	json := aDecoder readName.
	^ json = 'undefined'
		  ifTrue: [ YUndefined default ]
		  ifFalse: [ YJsonReader valueFrom: json ]
]

{ #category : 'accessing' }
YContentJson >> ref [

	^ 2
]

{ #category : 'writing' }
YContentJson >> writeValue: aValue on: anEncoder [

	anEncoder writeName: (aValue == YUndefined default
			 ifTrue: [ 'undefined' ]
			 ifFalse: [ YJsonWriter stringFrom: aValue ])
]
